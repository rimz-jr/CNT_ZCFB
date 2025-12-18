FUNCTION ZFB_RECV_PAYMENT_BC_RESULT .
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IS_HEADER) TYPE  ZCFBS_IF_HEADER
*"  EXPORTING
*"     VALUE(ES_RETURN) TYPE  ZCCAS_IF_RETURN
*"  TABLES
*"      IT_DATA STRUCTURE  ZCFBS2011 OPTIONAL
*"      ET_RETURN STRUCTURE  ZCFBS_IF_RETURN OPTIONAL
*"----------------------------------------------------------------------
************************************************************************
* System       : SAP
* Modules      : FB
* Func. Group  : ZFB_FG001
* Function ID  : ZFB_RECV_PAYMENT_BC_RESULT
* Func. Desc.  : FirmBanking 수신 확정 처리된 원화이체 내역을 SAP로 전송 처리
* Create Date  : 2025.04.25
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
      it_parameter = VALUE #( ( parameter = 'IS_HEADER' paramtype = 'I' value = REF #( is_header ) )
                              ( parameter = 'ES_RETURN' paramtype = 'E' value = REF #( es_return ) )
                              ( parameter = 'IT_DATA'   paramtype = 'T' value = REF #( it_data[]  ) )
                              ( parameter = 'ET_RETURN' paramtype = 'T' value = REF #( et_return[] ) ) )
    RECEIVING
      rv_end       = DATA(lv_end) ).
*
  CHECK lv_end IS INITIAL.

*--------------------------------------------------------------------*
* IFID : IF_FB_007
*--------------------------------------------------------------------*
  DATA: lt_send    TYPE TABLE OF zCfbt2010.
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
  ELSE.
    RANGES lr_tran_key FOR zCfbt2010-tran_key.
    DATA(lt_data) = it_data[].
    SELECT 'I' AS sign, 'EQ' AS option, a~tran_key AS low, @space AS high
      FROM @lt_data AS a
      INTO TABLE @lr_tran_key.
  ENDIF.

*. IT_DATA[] INITIAL 점검
  IF it_data[] IS INITIAL.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-001. "'수신된 데이터가 없습니다.'.
    EXIT.
  ENDIF.

*3. 수신된 IT_DATA[] 와 zCfbt2010 Table 에서 해당 조건에 대한 값을 추출하여 비교 검증 후,
* 상태값 업데이트 처리 및 업데이트 처리 결과에 따라 ET_RETUN[]을 구성한다.
*A.	zCfbt2010 TABLE 에서 해당 조건에 하는 값을 추출
  SELECT * INTO CORRESPONDING FIELDS OF TABLE lt_send
    FROM zCfbt2010
   WHERE bukrs        = lv_bukrs
     AND tran_date    >= is_header-ifdate   "20250508  hrbak
*     AND tran_date    = is_header-ifdate
     AND zfb_pay_stat = zfb01_v  "처리내역 확정  "스펙에 sr_type로  되어 있음!!확인!!
     AND tran_key     IN lr_tran_key.    "(IT_DATA[] 의 TRAN_KEY 값으로 RANGE 구성)

*B.	이체결과 데이터에 대한 상태값 업데이트 정보를 ‘TRAN_KEY’ 기준으로 zCfbt2010 테이블에 반영처리
  LOOP AT it_data.
    READ TABLE lt_send INTO DATA(ls_send) WITH KEY tran_key = it_data-tran_key.
    IF sy-subrc = 0.

      ls_send-rslt_ifid       = is_header-ifid.
      ls_send-rslt_if_trc_id  = is_header-if_trc_id.
      ls_send-rslt_date       = is_header-ifdate.
      ls_send-rslt_time       = is_header-iftime.
      ls_send-fee             = it_data-fee.
      ls_send-trsdt           = it_data-trsdt.         "20250508  hrbak
      ls_send-trstm           = it_data-trstm.
      ls_send-trxrespcode     = it_data-trxrespcode.
      ls_send-trxrespdesc     = it_data-trxrespdesc.
      ls_send-bankrespcode    = it_data-bankrespcode. "확인
      ls_send-bankrespdesc    = it_data-bankrespdesc. "확인
      ls_send-aedat           = sy-datlo. "sy-datum.
      ls_send-aezet           = sy-timlo. "sy-uzeit.
      ls_send-aenam           = sy-uname.

*14) zCfbt2010-ZFB_PAY_STAY   -> 해당 값은 아래의 거래응답코드, 삭제여부의 값에 따라 업데이트 처리 한다.
*※ 거래응답코드(TRXRESPCODE) / 삭제여부(DEL_YN) 에 따른 ZFB_PAY_STAT 업데이트 로직
*       1) DEL_YN = 'Y' 인 경우,  ZFB_PAY_STAT = 'D' 로 지정 처리
*         DEL_YN <> 'Y'인 경우,  아래 2) 항목을 수행
*       2) TRXRESPCODE = '0000' 인 경우, ZFB_PAY_STAT = 'O'  "이체 처리 정상
*         TRXRESPCODE <> '0000' 인 경우, ZFB_PAY_STAT = 'R'  "이체 처리 오류
*         -> TRXRESPCODE 는 API 호출에 대한 응답코드임, 최종 은행의 결과 코드값으로 결과처리
      ls_send-zfb_pay_stat = COND #( WHEN it_data-del_yn = 'Y' THEN 'D' ELSE
                                     COND #( WHEN ls_send-bankrespcode = '0000' THEN 'O' ELSE 'R' ) ).  "20250508 hrbak
*                                     COND #( WHEN ls_send-trxrespcode = '0000' THEN 'O' ELSE 'R' ) ).

      MODIFY zCfbt2010 FROM ls_send.
      IF sy-subrc = 0.
        lv_suc_cnt += 1.
        APPEND VALUE #( ifid      = is_header-ifid
                        if_trc_id = is_header-if_trc_id
                        tran_key  = it_data-tran_key
                        e_status  = zfb01_success
                        e_message = |{ sy-datlo }-{ sy-timlo } RFC SUCCESS.| )  TO et_return .
*                        e_message = |{ sy-datum }-{ sy-uzeit } RFC SUCCESS.| )  TO et_return .
      ELSE.
        lv_err_cnt += 1.
        APPEND VALUE #( ifid      = is_header-ifid
                        if_trc_id = is_header-if_trc_id
                        tran_key  = it_data-tran_key
                        e_status  = zfb01_error
                        e_message = |{ sy-datlo }-{ sy-timlo } RFC FAIL(SAP DB Modify Error).| )  TO et_return .  "20250509 hrbak
*                        e_message = |{ sy-datum }-{ sy-uzeit } RFC FAIL.| )  TO et_return .
      ENDIF.

    ELSE.   "zCfbt2010 없으면 에러
      lv_err_cnt += 1.
      APPEND VALUE #( ifid      = is_header-ifid
                      if_trc_id = is_header-if_trc_id
                      tran_key  = it_data-tran_key
                      e_status  = zfb01_error
                      e_message = |{ sy-datlo }-{ sy-timlo } RFC FAIL(TRAN_KEY Validation Error).| )  TO et_return .  "20250509 hrbak
*                      e_message = |{ sy-datum }-{ sy-uzeit } RFC FAIL.| )  TO et_return .
    ENDIF.
  ENDLOOP.

*. 최종 처리 결과
  "에러가 1건이라도 있는 경우 최종 결과는 에러
  IF lv_err_cnt IS NOT INITIAL.
    es_return-e_status = zfb01_error.
  ELSE.
    es_return-e_status = zfb01_success.
  ENDIF.

  DATA(lv_count) = lines( it_data ).
  DATA(lv_text)  = '(총: ' && lv_count && '건, 성공: ' && lv_suc_cnt && '건, 실패: ' && lv_err_cnt && '건)'.  "20250508 hrbak
*  DATA(lv_text)  = '(총: ' && lv_count && '건, 성공: ' && lv_suc_cnt && '건, 실패: ' && lv_suc_cnt && '건)'.
  es_return-e_message = is_header-ifid && '/' && is_header-if_trc_id && lv_text.

ENDFUNCTION.
