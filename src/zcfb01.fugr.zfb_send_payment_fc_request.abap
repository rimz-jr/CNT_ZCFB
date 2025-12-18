FUNCTION ZFB_SEND_PAYMENT_FC_REQUEST .
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IS_HEADER) TYPE  ZCFBS_IF_HEADER
*"  EXPORTING
*"     VALUE(ES_RETURN) TYPE  ZCCAS_IF_RETURN
*"  TABLES
*"      IT_DATA STRUCTURE  ZCFBS2020 OPTIONAL
*"      ET_RETURN STRUCTURE  ZCFBS_IF_RETURN OPTIONAL
*"----------------------------------------------------------------------
************************************************************************
* System       : SAP
* Modules      : FB
* Func. Group  : ZFB_FG001
* Function ID  : ZFB_SEND_PAYMENT_FC_REQUEST
* Func. Desc.  : SAP 에서 발생한 해외송금 요청 내역을 FirmBanking 시스템에 전송 처리
* Create Date  : 2025.05.29
* Create User  : CON_ABAP02(윤여진)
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

**       Global data declarations
  zcl_ca_if_log=>set_if_log(
    EXPORTING
      iv_if_id     = is_header-ifid
*      IV_IF_TRC_ID = is_header-IF_TRC_ID
      it_parameter = VALUE #( ( parameter = 'IS_HEADER' paramtype = 'I' value = REF #( is_header ) )
                              ( parameter = 'ES_RETURN' paramtype = 'E' value = REF #( es_return ) )
                              ( parameter = 'IT_DATA'   paramtype = 'T' value = REF #( it_data[]  ) )
                              ( parameter = 'ET_RETURN' paramtype = 'T' value = REF #( et_return[] ) ) )
    RECEIVING
      rv_end       = DATA(lv_end) ).

  CHECK lv_end IS INITIAL.

*--------------------------------------------------------------------*
* IFID : IF_FB_012
*--------------------------------------------------------------------*
  DATA: lt_temp TYPE TABLE OF zCfbt2020.
  DATA: lv_suc_cnt TYPE i,
        lv_err_cnt TYPE i.

*. IS_HEADER-CORP_BIZ_NO 값으로 회사코드 추출
  SELECT SINGLE bukrs INTO @DATA(lv_bukrs)
    FROM j_1bbranch
   WHERE stcd2 = @is_header-corp_biz_no.

  IF sy-subrc <> 0.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-004. "'사업자번호가 불일치 합니다.'.
    EXIT.
  ENDIF.


*원화이체 전송 대상이 되는 데이터를 추출하여 LT_TEMP[] 를 구성한다.
  SELECT * INTO CORRESPONDING FIELDS OF TABLE lt_temp
    FROM zCfbt2020
   WHERE bukrs        = lv_bukrs
     AND tran_date    >= is_header-ifdate
     AND zfb_pay_stat = zfb01_x.   "미처리
  IF lt_temp[] IS INITIAL.
    es_return-e_status = zfb01_s.
    es_return-e_message = '해외송금 전송 대상이 없습니다.'.
    EXIT.
  ENDIF.

*5. 추출된 LT_TEMP[] 를 LOOP 처리 로직은 ‘ZFB_SEND_PAYMENT_BC_REQUEST’ 의 로직을 그대로 COPY 처리하여 구성한다.
*         (예시)
  LOOP AT lt_temp INTO DATA(ls_temp).

    "IT_DATA 구성
    MOVE-CORRESPONDING ls_temp  TO it_data.
    it_data-if_trc_id  = is_header-if_trc_id.
    it_data-if_item_no = ls_temp-tran_cnt && ls_temp-tran_seq.
    MOVE-CORRESPONDING ls_temp TO it_data.
    APPEND it_data.

    "전송 DATA Modify 처리
    ls_temp-zfb_pay_stat    = zfb01_t.           "처리내역 전송
    ls_temp-send_ifid       = is_header-ifid.
    ls_temp-send_if_trc_id  = is_header-if_trc_id.
    ls_temp-send_if_item_no = ls_temp-tran_cnt && ls_temp-tran_seq.
    ls_temp-send_date       = is_header-ifdate.
    ls_temp-send_time       = is_header-iftime.
    ls_temp-aedat           = sy-datlo.  "sy-datum.
    ls_temp-aezet           = sy-timlo.  "sy-uzeit.
    ls_temp-aenam           = sy-uname.


    MODIFY zCfbt2020 FROM ls_temp.
    "MODIFY 결과에 따라 ET_RETURN 구성
    IF sy-subrc = 0.
      lv_suc_cnt += 1.
      APPEND VALUE #( ifid      = is_header-ifid
                      if_trc_id = is_header-if_trc_id
                      tran_key  = ls_temp-tran_key
                      e_status  = zfb01_success
                      e_message = |{ sy-datlo }-{ sy-timlo } RFC SUCCESS.| )  TO et_return .
*                      e_message = |{ sy-datum }-{ sy-uzeit } RFC SUCCESS.| )  TO et_return .
    ELSE.
      lv_err_cnt += 1.
      APPEND VALUE #( ifid      = is_header-ifid
                      if_trc_id = is_header-if_trc_id
                      tran_key  = ls_temp-tran_key
                      e_status  = zfb01_error
                      e_message = |{ sy-datlo }-{ sy-timlo } RFC FAIL(SAP DB Modify Error).| )  TO et_return .
*                      e_message = |{ sy-datum }-{ sy-uzeit } RFC FAIL(SAP DB Modify Error).| )  TO et_return .
    ENDIF.
  ENDLOOP.


*  최종 처리 결과
  "에러가 1건이라도 있는 경우 최종 결과는 에러
  IF lv_err_cnt IS NOT INITIAL.
    es_return-e_status = zfb01_error.
  ELSE.
    es_return-e_status = zfb01_success.
  ENDIF.

  "MESSAGE 구성
  DATA(lv_count) = lines( lt_temp ).
  DATA(lv_text)  = '(총: ' && lv_count && '건, 성공: ' && lv_suc_cnt && '건, 실패: ' && lv_err_cnt && '건)'.
  es_return-e_message = is_header-ifid && '/' && is_header-if_trc_id && lv_text.


ENDFUNCTION.
