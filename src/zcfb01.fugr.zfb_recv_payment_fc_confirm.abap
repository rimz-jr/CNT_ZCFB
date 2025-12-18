FUNCTION ZFB_RECV_PAYMENT_FC_CONFIRM .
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
      it_parameter = VALUE #( ( parameter = 'IS_HEADER' paramtype = 'I' value = REF #( is_header ) )
                              ( parameter = 'ES_RETURN' paramtype = 'E' value = REF #( es_return ) )
                              ( parameter = 'IT_DATA'   paramtype = 'T' value = REF #( it_data[]  ) )
                              ( parameter = 'ET_RETURN' paramtype = 'T' value = REF #( et_return[] ) ) )
    RECEIVING
      rv_end       = DATA(lv_end) ).

  CHECK lv_end IS INITIAL.

*--------------------------------------------------------------------*
* IFID : IF_FB_013
*--------------------------------------------------------------------*
  DATA: lt_send    TYPE TABLE OF zcfbt2020.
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

*. IT_DATA[]  IS INITIAL 인 경우, 에러 처리 후 종료
  IF it_data[] IS INITIAL.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-001.  "수신된 데이터가 없습니다.
    EXIT.
  ELSE.
    RANGES lr_tran_key FOR zcfbt2020-tran_key.
    DATA(lt_data) = it_data[].
    SELECT 'I' AS sign, 'EQ' AS option, a~tran_key AS low, @space AS high
      FROM @lt_data AS a
      INTO TABLE @lr_tran_key.
  ENDIF.

*수신된 IT_DATA[] 의 ‘TRAN_KEY’에 대응되는 내역을 zcfbt2020 Table 에서 추출하여 구성한다.
  SELECT * INTO CORRESPONDING FIELDS OF TABLE lt_send
    FROM zcfbt2020
   WHERE bukrs        = lv_bukrs
     AND tran_date    >= is_header-ifdate
     AND zfb_pay_stat = 'T'   "전송
     AND tran_key     IN lr_tran_key.    "(IT_DATA[] 의 TRAN_KEY 값으로 RANGE 구성)


*IT_DATA 를 LOOP 처리하면서, 4번과정에서 추출된 내역과 검증하여, zcfbt2020 테이블을 업데이트 처리한다.
  LOOP AT it_data.
    READ TABLE lt_send INTO DATA(ls_send) WITH KEY tran_key = it_data-tran_key.
    IF sy-subrc = 0.

      ls_send-zfb_pay_stat    = 'V'.   "수신확정
      ls_send-conf_ifid       = is_header-ifid.
      ls_send-conf_if_trc_id  = is_header-if_trc_id.
      ls_send-conf_if_item_no = it_data-if_item_no.
      ls_send-conf_date       = is_header-ifdate.
      ls_send-conf_time       = is_header-iftime.
      ls_send-aedat           = sy-datlo. "sy-datum.
      ls_send-aezet           = sy-timlo. "sy-uzeit.
      ls_send-aenam           = sy-uname.


      "MODIFY 처리
      MODIFY zcfbt2020 FROM ls_send.
      IF sy-subrc = 0.
        "성공
        lv_suc_cnt += 1.
        APPEND VALUE #( ifid     = is_header-ifid
                       if_trc_id = is_header-if_trc_id
                       tran_key  = it_data-tran_key
                       e_status  = zfb01_success
                       e_message = |{ sy-datlo }-{ sy-timlo } RFC SUCCESS.| )  TO et_return .
*                       e_message = |{ sy-datum }-{ sy-uzeit } RFC SUCCESS.| )  TO et_return .

      ELSE.
        "실패
        lv_err_cnt += 1.
        APPEND VALUE #( ifid    = is_header-ifid
                      if_trc_id = is_header-if_trc_id
                      tran_key  = it_data-tran_key
                      e_status  = zfb01_error
                      e_message = |{ sy-datlo }-{ sy-timlo } RFC FAIL(SAP DB Modify Error).| )  TO et_return .
*                      e_message = |{ sy-datum }-{ sy-uzeit } RFC FAIL(SAP DB Modify Error).| )  TO et_return .
      ENDIF.

    ELSE.      "대상건이 zcfbt2020없는 경우
      "실패
      lv_err_cnt += 1.
      APPEND VALUE #( ifid    = is_header-ifid
                    if_trc_id = is_header-if_trc_id
                    tran_key  = it_data-tran_key
                    e_status  = zfb01_error
                    e_message = |{ sy-datlo }-{ sy-timlo } RFC FAIL(TRAN_KEY Validation Error).| )  TO et_return .
*                    e_message = |{ sy-datum }-{ sy-uzeit } RFC FAIL(TRAN_KEY Validation Error).| )  TO et_return .
    ENDIF.
    CLEAR ls_send.

  ENDLOOP.

*최종 처리 결과
  "에러가 1건이라도 있는 경우 최종 결과는 에러
  IF lv_err_cnt IS NOT INITIAL.
    es_return-e_status = zfb01_error.
  ELSE.
    es_return-e_status = zfb01_success.
  ENDIF.

  "MESSAGE 구성
  DATA(lv_count) = lines( it_data ).
  DATA(lv_text)  = '(총: ' && lv_count && '건, 성공: ' && lv_suc_cnt && '건, 실패: ' && lv_err_cnt && '건)'.  "20250508 hrbak
  es_return-e_message = is_header-ifid && '/' && is_header-if_trc_id && lv_text.

ENDFUNCTION.
