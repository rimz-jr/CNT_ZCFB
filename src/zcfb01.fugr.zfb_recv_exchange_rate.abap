FUNCTION zfb_recv_exchange_rate .
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IS_HEADER) TYPE  ZCFBS_IF_HEADER
*"  EXPORTING
*"     VALUE(ES_RETURN) TYPE  ZCCAS_IF_RETURN
*"  TABLES
*"      IT_DATA STRUCTURE  ZCFBS0030 OPTIONAL
*"      ET_RETURN STRUCTURE  ZCFBS_IF_RETURN OPTIONAL
*"----------------------------------------------------------------------
************************************************************************
* System       : SAP
* Modules      : FB
* Func. Group  : ZFB_FG001
* Function ID  : ZFB_RECV_EXCHANGE_RATE
* Func. Desc.  : [FB] 환율정보 수신 (FirmBanking -> SAP)
* Create Date  : 2025.03.31
* Create User  : CON_ABAP02
************************************************************************
*                       Change History
* ---------  ----------  --------------  ------------------------------
* Chg. No    Chg. Date   Chg. User          Change Desc.
* ---------  ----------  --------------  ------------------------------
*
************************************************************************
*--------------------------------------------------------------------*
* 인바운드 RFC의 경우 펑션 로직 최상단에 아래와 같은 로그 메소드를
* 반드시 명시해야 하며 리턴값 값이 NULL인 경우에만
* 로직 처리가 수행되도록 리턴값을 체크해야한다.
*--------------------------------------------------------------------*

*       Global data declarations
  zcl_ca_if_log=>set_if_log(
    EXPORTING
      iv_if_id     = is_header-ifid
      iv_if_trc_id = is_header-if_trc_id
      it_parameter = VALUE #( ( parameter = 'IS_HEADER' paramtype = 'I' value = REF #( is_header ) )
                              ( parameter = 'ES_RETURN' paramtype = 'E' value = REF #( es_return ) )
                              ( parameter = 'IT_DATA'   paramtype = 'T' value = REF #( it_data[]  ) )
                              ( parameter = 'ET_RETURN' paramtype = 'T' value = REF #( et_return[] ) ) )
    RECEIVING
      rv_end       = DATA(lv_end) ).

  CHECK lv_end IS INITIAL.

*--------------------------------------------------------------------*
* IFID : IF_FB_003
*--------------------------------------------------------------------*
  DATA: lt_save   TYPE TABLE OF zcfbt0030,
        lt_return TYPE TABLE OF zcfbs_if_return,
        lt_tcurr  TYPE TABLE OF tcurr .
  DATA: ls_tcurr    TYPE tcurr  .
  DATA: lv_suc_cnt TYPE i,
        lv_err_cnt TYPE i .


*1. K-accounting 펌뱅킹 시스템에서 하나은행의 최초고시회차 환율 정보를 수신처리
*1. 하나은행의 최초 고시회차 환율 정보를 수신처리(I/F 방식 INBOUND: K-accounting -> SAP)

*2. IT_DATA[] 가 적재 데이터 점검
*-. Initial이 아닌 경우, 아래 로직대로 계속 진행 / Initial 인 경우 에러 처리 후 Stop.
  IF it_data[] IS INITIAL.
    APPEND VALUE #( e_status  = zfb01_error
                    e_message = TEXT-001 )  TO et_return .   "'수신된 데이터가 없습니다.'.


    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-001. "'수신된 데이터가 없습니다.'.

    EXIT.
  ENDIF.


*3. IT_DATA[]와 Import 파라미터의 ‘IFID’를 조합하여 ‘LT_SAVE’ Internal Table 구성 후,
*zcfbt0030 테이블에 Modify 처리
  lt_save = VALUE #( FOR ls_data IN it_data[]
                    ( VALUE #( BASE CORRESPONDING #( ls_data )
                               ifid  = is_header-ifid
                               if_trc_id = is_header-if_trc_id
                               erdat = sy-datlo
                               erzet = sy-timlo
                               ernam = sy-uname
                               aedat = sy-datlo
                               aezet = sy-timlo
                               aenam = sy-uname ) ) ).

*                               erdat = sy-datum
*                               erzet = sy-uzeit
*                               ernam = sy-uname
*                               aedat = sy-datum
*                               aezet = sy-uzeit
*                               aenam = sy-uname ) ) ).

  CHECK lt_save IS NOT INITIAL.
  MODIFY zcfbt0030 FROM TABLE lt_save.

*4. zcfbt0030의 Modify 결과에 따라 ET_RETURN 구성
*   -. 정상적으로 처리된 경우/ E_STATUS  : S  E_MESSAGE : ‘성공적으로 처리되었습니다.’
*   -. 실패 처리된 경우 / E_STATUS  : E E_MESSAGE : ‘에러가 발생하여 저장하지 못했습니다.’
  IF sy-subrc = 0.
    lt_return = VALUE #( FOR ls_savec IN lt_save[]
                       ( VALUE #( BASE CORRESPONDING #( ls_savec )
                                  e_status = zfb01_s
                                  e_message = TEXT-002 ) ) ).
    COMMIT WORK.
  ELSE.
    lt_return = VALUE #( FOR ls_savec IN lt_save[]
                       ( VALUE #( BASE CORRESPONDING #( ls_savec )
                                  e_status = zfb01_e
                                  e_message = TEXT-003 ) ) ).
    DATA(lv_chk) = zfb01_x.
    ROLLBACK WORK.
  ENDIF.

  et_return[] = lt_return[].

*. es_return : DB 처리 결과
  DATA(lv_count) = lines( et_return ).

  IF lv_chk IS INITIAL.
    lv_suc_cnt         = lv_count.
    es_return-e_status = zfb01_success.
  ELSE.
    lv_err_cnt         = lv_count.
    es_return-e_status = zfb01_error.
  ENDIF.

  DATA(lv_text)  = '(총: ' && lv_count && '건, 성공: ' && lv_suc_cnt && '건, 실패: ' && lv_err_cnt && '건)'.
  es_return-e_message = is_header-ifid && '/' && is_header-if_trc_id && lv_text.


*5. LT_SAVE의 Loop 처리를 통해 수신된 데이터의 통화코드(ISOCODE) TCURC 테이블
*등록 여부 점검하고, TCURC 테이블에 등록된 통화코드만 'MODIFY_TCURR' 펑션을 통해 환율 등록 처리
** Conversion -> GDATU : CONVERSION_EXIT_INVDT_INPUT
  CHECK lv_chk IS INITIAL.

  LOOP AT lt_save INTO DATA(ls_save).

    SELECT SINGLE waers
      FROM tcurc
      INTO @DATA(lv_waers)
     WHERE waers = @ls_save-isocode.

    IF lv_waers IS NOT INITIAL.

      ls_tcurr-kurst = zfb01_m.          "평균환율의 표준환산
      ls_tcurr-fcurr = ls_save-isocode.
      ls_tcurr-tcurr = zfb01_krw.

      CALL FUNCTION 'CONVERSION_EXIT_INVDT_INPUT'
        EXPORTING
          input  = ls_save-basicdate
        IMPORTING
          output = ls_tcurr-gdatu.

      ls_tcurr-ukurs = ls_save-tradbasicrate. "매매 기준율

      APPEND ls_tcurr TO lt_tcurr.
      CLEAR lv_waers.
    ENDIF.

  ENDLOOP.

  IF lt_tcurr[] IS NOT INITIAL.
    SET UPDATE TASK LOCAL.

    CALL FUNCTION 'MODIFY_TCURR'
      TABLES
        t_tcurr = lt_tcurr.
  ENDIF.


ENDFUNCTION.
