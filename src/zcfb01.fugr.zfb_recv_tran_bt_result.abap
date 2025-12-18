FUNCTION ZFB_RECV_TRAN_BT_RESULT .
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IS_HEADER) TYPE  ZCFBS_IF_HEADER
*"  EXPORTING
*"     VALUE(ES_RETURN) TYPE  ZCCAS_IF_RETURN
*"  TABLES
*"      IT_DATA STRUCTURE  ZCFBS1021 OPTIONAL
*"      ET_RETURN STRUCTURE  ZCFBS_IF_RETURN OPTIONAL
*"----------------------------------------------------------------------
************************************************************************
* System       : SAP
* Modules      : FB
* Func. Group  : ZFB_FG001
* Function ID  : ZFB_RECV_TRAN_BT_RESULT
* Func. Desc.  : FirmBanking 에서 처리한 집금 처리 결과를 수신받아
*                계좌간대체 처리 전표를 처리
* Create Date  : 2025.04.29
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

*       Global data declarations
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
* IFID : IF_FB_004
*--------------------------------------------------------------------*
  DATA: lt_save TYPE TABLE OF zCfbt1021,
        ls_save LIKE LINE OF  lt_save.
  DATA: lt_temp TYPE TABLE OF zCfbs1021,
        ls_temp LIKE LINE OF  lt_temp.
  DATA: lv_suc_cnt TYPE i,
        lv_err_cnt TYPE i.
  DATA: lv_val_out,
        lv_val_in.

*1. IS_HEADER-CORP_BIZ_NO 값으로 회사코드 정보 추출
  SELECT SINGLE bukrs INTO @DATA(lv_bukrs)
    FROM j_1bbranch
   WHERE stcd2 = @is_header-corp_biz_no.
  IF sy-subrc <> 0.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-004. "'사업자번호가 불일치 합니다.'.
    EXIT.
  ENDIF.

*2. IT_DATA[] INITIAL 점검
  IF it_data[] IS INITIAL.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-001. "'수신된 데이터가 없습니다.'.
    EXIT.
  ELSE.
    DATA(lv_count) = lines( it_data ).
  ENDIF.


*3. IT_DATA[] 의 출금계좌 / 입금계좌에 대한 SAP 등록 여부를 점검한다.
*   1) zCfbt0010 테이블에서 등록된 자사 예금계좌 정보를 추출한다.
  DATA: lt_master TYPE TABLE OF zCfbt0010.
  SELECT *
    INTO CORRESPONDING FIELDS OF TABLE lt_master
    FROM zCfbt0010
   WHERE bukrs = lv_bukrs
     AND banks = 'KR'
   ORDER BY bankl zfb_bankn.


*4. Check  it_data[]
*    1) 입금은행,입금계좌 / 출금은행,출금계좌가 등록 여부 점검
*    2) 집금처리 내역 중복수신 여부 점검
  LOOP AT it_data.
    "-- 출금계좌 / 입금계좌 등록 여부 점검
    CLEAR: lv_val_in, lv_val_out, ls_save.
    READ TABLE lt_master INTO DATA(ls_master) WITH KEY bankl      = it_data-inbankcd
                                                       zfb_bankn  = it_data-inacctno
                                                       BINARY SEARCH.
    IF sy-subrc = 0.
      lv_val_in = 'X'.
    ENDIF.

    CLEAR ls_master.
    READ TABLE lt_master INTO ls_master WITH KEY bankl      = it_data-outbankcd
                                                 zfb_bankn  = it_data-outacctno
                                                 BINARY SEARCH.
    IF sy-subrc = 0.
      lv_val_out = 'X'.
    ENDIF.

    "-- 출금,입금 계좌 모두 등록된 경우, 기존 수신내역 추가 검증
    IF lv_val_in = 'X' AND lv_val_out = 'X'.
      "집금내역 수신내역 기등록 여부 점검
      CLEAR ls_temp.
      SELECT SINGLE * INTO CORRESPONDING FIELDS OF ls_temp
        FROM zCfbt1021
       WHERE bukrs = lv_bukrs
         AND dt_trandate = it_data-dt_trandate
         AND jukyo_key   = it_data-jukyo_key.

      IF sy-subrc <> 0.
        "1차 점검 성공 대상에 대해 lt_save 에 적재(zfbt1021)
        MOVE-CORRESPONDING it_data TO ls_save.
        ls_save-bukrs  = lv_bukrs.
        ls_save-ifid   = is_header-ifid.
        ls_save-ifdate = is_header-ifdate.
        ls_save-iftime = is_header-iftime.
        ls_save-erdat  = sy-datlo.  "sy-datum.
        ls_save-erzet  = sy-timlo.  "sy-uzeit.
        ls_save-ernam  = sy-uname.
        APPEND ls_save TO lt_save.

        "1차 점검 성공 대상에 대해 lt_temp 에 적재(et_return)
        MOVE-CORRESPONDING it_data TO ls_temp.
        APPEND ls_temp TO lt_temp.


        "집금내역 수신내역이 존재하는 경우, 에러
      ELSE.
        DATA(lv_err) = zfb01_x.
        APPEND VALUE #( ifid      = is_header-ifid
                        if_trc_id = is_header-if_trc_id
                        tran_key  = it_data-tran_key
                        e_status  = zfb01_error
                        e_message = |{ sy-datlo }-{ sy-timlo } RFC FAIL(TRAN_KEY Validation Error).| )  TO et_return .
*                        e_message = |{ sy-datum }-{ sy-uzeit } RFC FAIL(TRAN_KEY Validation Error).| )  TO et_return .

        "오류 카운트
        lv_err_cnt += 1.
      ENDIF.

      "-- 출금, 입금계좌 미등록 상태인 경우, 에러 처리
    ELSE.
      lv_err = zfb01_x.
      APPEND VALUE #( ifid      = is_header-ifid
                      if_trc_id = is_header-if_trc_id
                      tran_key  = it_data-tran_key
                      e_status  = zfb01_error
                      e_message = |{ sy-datlo }-{ sy-timlo } RFC FAIL(SAP에 미등록된 계좌번호 입니다).| )  TO et_return .
*                      e_message = |{ sy-datum }-{ sy-uzeit } RFC FAIL(SAP에 미등록된 계좌번호 입니다).| )  TO et_return .

      "오류 카운트
      lv_err_cnt += 1.
    ENDIF.
  ENDLOOP.


*5 .
*-. INSERT 처리 결과에 따라, ET_RETURN을 구성한다.
*  ※ I/F 의 성공, 실패는 데이터의 적재 유무로 판단한다.
*    전표처리의 오류는 Program 에서 확인하여, 사용자가 재처리 한다.
  TRY.
      INSERT zCfbt1021 FROM TABLE @lt_save.
    CATCH cx_root.
      DATA(lv_error) = zfb01_error.
*      es_return = VALUE #( e_status = zfb01_e e_message = TEXT-m01 ).  "Data insert error.
  ENDTRY.

  IF lv_error IS INITIAL.  "INSERT 성공
    COMMIT WORK.

    "- et_return : DB 처리 결과
    LOOP AT lt_temp INTO ls_temp.
      MOVE-CORRESPONDING ls_temp TO et_return.
      et_return-ifid       = is_header-ifid.
      et_return-e_status   = zfb01_success.
      et_return-e_message  = |{ sy-datlo }-{ sy-timlo } RFC SUCCESS.|.
*      et_return-e_message  = |{ sy-datum }-{ sy-uzeit } RFC SUCCESS.|.
      APPEND et_return.

      "성공 카운트
      lv_suc_cnt += 1.
    ENDLOOP.

    "- es_return : DB 처리 결과
    DATA(lv_text)  = '(총: ' && lv_count && '건, 성공: ' && lv_suc_cnt && '건, 실패: ' && lv_err_cnt && '건)'.

    IF lv_err_cnt IS INITIAL.
      es_return-e_status = zfb01_success.
    ELSE.
      es_return-e_status = zfb01_error.
    ENDIF.
    es_return-e_message = is_header-ifid && '/' && is_header-if_trc_id && lv_text.

  ELSE.            "INSERT 실패
    ROLLBACK WORK.

    "- et_return : DB 처리 결과
    LOOP AT lt_temp INTO ls_temp.
      MOVE-CORRESPONDING ls_temp TO et_return.
      et_return-ifid       = is_header-ifid.
      et_return-e_status   = zfb01_error.
      et_return-e_message  = |{ sy-datlo }-{ sy-timlo } RFC FAIL(SAP DB Insert Error).|.
*      et_return-e_message  = |{ sy-datum }-{ sy-uzeit } RFC FAIL(SAP DB Insert Error).|.
      APPEND et_return.

      "오류 카운트
      lv_err_cnt += 1.
    ENDLOOP.

    "- es_return : DB 처리 결과
    lv_text = '(총: ' && lv_count && '건, 성공: ' && lv_suc_cnt && '건, 실패: ' && lv_err_cnt && '건)'.
    es_return-e_status = zfb01_error.
    es_return-e_message = is_header-ifid && '/' && is_header-if_trc_id && lv_text.
    EXIT.
  ENDIF.


*--------------------------------------------------------------------*
* 최종 저장처리된 집금 수신  내역에 대한 전표 처리
*--------------------------------------------------------------------*
*6.
* LOOP LT_SAVE[] 를 수행하면서, 계좌간 대체 전표 데이터를 구성하여 전표처리를 수행한다.
  DATA lv_mode        TYPE rfpdo-allgazmd.
  DATA lv_belnr       TYPE belnr_d.
  DATA lv_gjahr       TYPE gjahr.
  DATA it_bbkpf       TYPE STANDARD TABLE OF bbkpf.
  DATA it_bbseg       TYPE STANDARD TABLE OF bbseg.
  DATA et_msg         TYPE STANDARD TABLE OF fimsg.

  lv_mode = 'N'.

  LOOP AT lt_save INTO ls_save.

*전표처리를 위한 예금계정을 추출한다.
    CLEAR ls_master.
    READ TABLE lt_master INTO ls_master WITH KEY bankl     = ls_save-inbankcd
                                                 zfb_bankn = ls_save-inacctno.
    IF sy-subrc = 0.
      DATA(lv_hkont_in) = ls_master-hkont.
    ENDIF.

    CLEAR ls_master.
    READ TABLE lt_master INTO ls_master WITH KEY bankl     = ls_save-outbankcd
                                                 zfb_bankn = ls_save-outacctno.
    IF sy-subrc = 0.
      DATA(lv_hkont_out) = ls_master-hkont.
    ENDIF.

*“BKPF
    APPEND VALUE #( tcode = 'FB01'
                    bukrs = lv_bukrs
                    blart = 'T1'
                    waers = 'KRW'
                    bktxt = ls_save-jukyo_key
                    budat = ls_save-dt_trandate
                    bldat = ls_save-dt_trandate )  TO it_bbkpf.

*“LINE : 입금
    APPEND VALUE #( newbs = '40'
                    newko = lv_hkont_in
                    wrbtr = ls_save-outamt
                    sgtxt = ls_save-jukyo_key
                    valut = ls_save-dt_trandate )  TO it_bbseg.
*“LINE : 출금
    APPEND VALUE #( newbs = '50'
                    newko = lv_hkont_out
                    wrbtr = ls_save-outamt
                    sgtxt = ls_save-jukyo_key
                    valut = ls_save-dt_trandate )  TO it_bbseg.

*ZFI_DOC_POSTING
*    CALL FUNCTION 'ZFI_DOC_POSTING'
*      EXPORTING
*        iv_post_type = 'C'
*        iv_bdc_mode  = lv_mode
*      TABLES
*        it_bbkpf     = it_bbkpf
*        it_bbseg     = it_bbseg
*        et_msg       = et_msg.
*


    CALL FUNCTION 'ZCFI_POSTING_DOCUMENT'
      EXPORTING
        i_rfbifunct     = 'C'
        i_cmode         = lv_mode
*     IMPORTING
*       E_BUKRS         =
*       E_BELNR         =
*       E_GJAHR         =
*       E_MESSAGE       =
      TABLES
        t_bbkpf         = it_bbkpf
        t_bbseg         = it_bbseg
*       T_BWITH         =
        t_fimsg         = et_msg
*       T_BBTAX         =
*       T_BSELK         =
*       T_BSELP         =
*       T_BSELP2        =
      EXCEPTIONS
        no_posting_data = 1
        error_mode      = 2
        posting_error   = 3
        OTHERS          = 4.
    IF sy-subrc <> 0.
* Implement suitable error handling here
    ENDIF.


    READ TABLE et_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
    IF sy-subrc = 0.  "전표생성
*      전표가 성공인 경우,
      ls_save-belnr = ls_msg-msgv1.
      ls_save-gjahr = ls_save-dt_trandate+0(4).
      PERFORM make_message USING ls_msg CHANGING ls_save-message.

*      zfbt1021 테이블에서 해당하는 아래의 필드 값에 대해 update(modify) 처리 한다.
      ls_save-belnr = ls_save-belnr.
      ls_save-gjahr = ls_save-gjahr.
      ls_save-message = ls_save-message.
      ls_save-aedat = sy-datlo. "sy-datum.
      ls_save-aezet = sy-timlo. "sy-uzeit.
      ls_save-aenam = sy-uname.
      MODIFY zCfbt1021 FROM ls_save.

    ELSE.
*      전표가 실패인 경우, 전표 처리 결과 메시지 구성
      READ TABLE et_msg INTO ls_msg WITH KEY msgty = 'E'.
      IF sy-subrc = 0.
        PERFORM make_message USING ls_msg CHANGING ls_save-message.
      ELSE.   "필요없을 듯 하긴 함
        ls_msg = et_msg[ 1 ].
        PERFORM make_message USING ls_msg CHANGING ls_save-message.
      ENDIF.

      ls_save-message = ls_save-message.
      ls_save-aedat = sy-datlo. "sy-datum.
      ls_save-aezet = sy-timlo. "sy-uzeit.
      ls_save-aenam = sy-uname.
      MODIFY zCfbt1021 FROM ls_save.
    ENDIF.

    CLEAR : lv_hkont_in, lv_hkont_out, it_bbkpf, it_bbkpf[], it_bbseg, it_bbseg[].

  ENDLOOP.


ENDFUNCTION.
