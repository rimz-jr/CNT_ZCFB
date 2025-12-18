FUNCTION ZFB_RECV_DEPOSIT_VA_LIST .
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IS_HEADER) TYPE  ZCFBS_IF_HEADER
*"  EXPORTING
*"     VALUE(ES_RETURN) TYPE  ZCCAS_IF_RETURN
*"  TABLES
*"      IT_DATA STRUCTURE  ZCFBS3010 OPTIONAL
*"      ET_RETURN STRUCTURE  ZCFBS_IF_RETURN OPTIONAL
*"----------------------------------------------------------------------
************************************************************************
* System       : SAP
* Modules      : FB
* Func. Group  : ZFB_FG001
* Function ID  : ZFB_RECV_DEPOSIT_VA_LIST
* Func. Desc.  : FirmBanking 가상계좌 입금 통지를 기반으로 가상계좌 입금내역을 수신
* Create Date  : 2025.05.02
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
*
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
* IFID : IF_FB_010
*--------------------------------------------------------------------*
  DATA: lt_save    TYPE TABLE OF zcfbt3010,
        ls_save    LIKE LINE OF  lt_save.
  DATA: lt_temp    TYPE TABLE OF zcfbs3010,
        ls_temp    LIKE LINE OF  lt_temp.
  DATA: lv_suc_cnt TYPE i,
        lv_err_cnt TYPE i.


*1. IS_HEADER-CORP_BIZ_NO 값으로 회사코드 정보 추출
  SELECT SINGLE bukrs INTO @DATA(lv_bukrs)
    FROM j_1bbranch
   WHERE stcd2 = @is_header-corp_biz_no.
  IF sy-subrc <> 0.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-004. "'사업자번호가 불일치 합니다.'.
    EXIT.
  ENDIF.


*2. IT_DATA[]  IS INITIAL 인 경우, 에러 처리 후 종료
  IF it_data[] IS INITIAL.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-001. "'수신된 데이터가 없습니다.'.
    EXIT.
  ELSE.
    DATA(lv_count) = lines( it_data ).
  ENDIF.


*3. 중복 TRAN_KEY 추출
  DATA(lt_data) = it_data[].
  SELECT b~tran_key
    FROM @lt_data AS a INNER JOIN zcfbt3010 AS b
                               ON a~tran_key = b~tran_key
   WHERE b~bukrs = @lv_bukrs
    INTO TABLE @DATA(lt_zcfbt3010).


*4. Check it_data
  DATA: ls_zcfbt3010 LIKE LINE OF lt_zcfbt3010.

  LOOP AT it_data.
    "-- TRAN_KEY 중복값 점검
    CLEAR ls_zcfbt3010.
    READ TABLE lt_zcfbt3010 INTO ls_zcfbt3010
      WITH KEY tran_key = it_data-tran_key.

    "-- TRAN_KEY 중복값 점검 오류
    IF sy-subrc = 0.
      APPEND VALUE #( ifid      = is_header-ifid
                      if_trc_id = is_header-if_trc_id
                      tran_key  = it_data-tran_key
                      e_status  = zfb01_error
                      e_message = |{ sy-datlo }-{ sy-timlo } RFC FAIL(TRAN_KEY Validation Error).| )  TO et_return .
*                      e_message = |{ sy-datum }-{ sy-uzeit } RFC FAIL(TRAN_KEY Validation Error).| )  TO et_return .

      "오류 카운트
      lv_err_cnt += 1.

    "-- TRAN_KEY 중복값 점검 성공
    ELSE.
      "1차 점검 성공 대상 lt_save 적재(zcfbt3010)
      MOVE-CORRESPONDING it_data TO ls_save.
      ls_save-bukrs  = lv_bukrs.
      ls_save-ifid   = is_header-ifid.
      ls_save-ifdate = is_header-ifdate.
      ls_save-iftime = is_header-iftime.
      ls_save-erdat  = sy-datlo."sy-datum.
      ls_save-erzet  = sy-timlo."sy-uzeit.
      ls_save-ernam  = sy-uname.
      APPEND ls_save TO lt_save.

      "1차 점검 성공 대상 lt_temp 적재(et_return)
      MOVE-CORRESPONDING it_data TO ls_temp.
      APPEND ls_temp TO lt_temp.
    ENDIF.

  ENDLOOP.


*5. Insert 처리
  TRY.
      INSERT zcfbt3010 FROM TABLE @lt_save.
    CATCH cx_root.
      DATA(lv_error) = zfb01_error.
  ENDTRY.


*6. 최종 처리 결과를 ES_RETURN 에 담는다.
  IF lv_error IS INITIAL.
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


  ELSE.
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
  ENDIF.

ENDFUNCTION.
