FUNCTION ZFB_RECV_BOOK_BS_RESULT .
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IS_HEADER) TYPE  ZCFBS_IF_HEADER
*"  EXPORTING
*"     VALUE(ES_RETURN) TYPE  ZCCAS_IF_RETURN
*"  TABLES
*"      IT_DATA STRUCTURE  ZCFBS1010 OPTIONAL
*"      ET_RETURN STRUCTURE  ZCFBS_IF_RETURN OPTIONAL
*"----------------------------------------------------------------------
************************************************************************
* System       : SAP
* Modules      : FB
* Func. Group  : ZFB_FG001
* Function ID  : ZFB_RECV_BOOK_LIST
* Func. Desc.  : FirmBanking 에서 처리한 입출금 거래내역의 스크랩핑 처리 결과를 수신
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
* IFID : IF_FB_008
*--------------------------------------------------------------------*
  DATA: lt_save TYPE TABLE OF zcfbt1010.
  DATA lt_return TYPE TABLE OF zcfbs_if_return.

*IS_HEADER-CORP_BIZ_NO 값으로 회사코드 정보 추출
  SELECT SINGLE bukrs INTO @DATA(lv_bukrs)
    FROM j_1bbranch
   WHERE stcd2 = @is_header-corp_biz_no.
  IF sy-subrc <> 0.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-004. "'사업자번호가 불일치 합니다.'.
    EXIT.
  ENDIF.

*IT_DATA[] INITIAL 점검
  IF it_data[] IS INITIAL.
    es_return-e_status  = zfb01_error.
    es_return-e_message = TEXT-001. "'수신된 데이터가 없습니다.'.
    EXIT.
  ELSE.
    DATA(lv_count) = lines( it_data ).
  ENDIF.


*데이터 검증에 이상이 없는 경우, 수신된 IT_DATA[]를 기준으로 zcfbt1010 Table 에 MODIFY 처리를 위한 LT_SAVE를 구성한다.
*※ 은행시재 데이터는 참고 목적의 데이터이므로 중복 수신 여부 등을 점검하지 않고 수신 받은 데이터 기준으로 MODIFY 처리한다.
  lt_save = VALUE #( FOR ls_data IN it_data[]
                    ( VALUE #( BASE CORRESPONDING #( ls_data )
                               bukrs    = lv_bukrs
                               tran_key = ls_data-clsd_date && ls_data-bankcd && ls_data-currcd && ls_data-acct_no
                               ifid     = is_header-ifid
                               erdat = sy-datlo
                               erzet = sy-timlo
                               ernam = sy-uname  ) ) ).

*                               erdat = sy-datum
*                               erzet = sy-uzeit
*                               ernam = sy-uname  ) ) ).

*5. Insert 처리
  TRY.
      MODIFY zcfbt1010 FROM TABLE lt_save.
    CATCH cx_root.
      DATA(lv_error) = zfb01_error.
  ENDTRY.

  IF lv_error IS INITIAL.
    COMMIT WORK.
*6. LT_SAVE[] 데이터를 zcfbt1010 TABLE 에 MODIFY 처리 하고, 처리 결과에 따라
*Es_return 과 et_return[] 을 구성한다.
*-. MODIFY 결과가 성공인 경우,
*  “#ES_RETURN 구성
    DATA(lv_text)  = '(총: ' && lv_count && '건, 성공: ' && lv_count && '건, 실패: ' && ' 0 건)'.
    es_return-e_status  = zfb01_success.
    es_return-e_message = is_header-ifid && '/' && is_header-if_trc_id && lv_text.

*“#ET_RETRUN 구성
    lt_return = VALUE #( FOR ls_save IN lt_save[]
                       ( VALUE #( BASE CORRESPONDING #( ls_save )
                        ifid       = is_header-ifid
                        if_trc_id  = is_header-if_trc_id
                        e_status   = zfb01_success
                        e_message  = |{ sy-datlo }-{ sy-timlo } RFC SUCCESS.| ) ) ).
*                        e_message  = |{ sy-datum }-{ sy-uzeit } RFC SUCCESS.| ) ) ).

  ELSE.
    ROLLBACK WORK.

* -. MODIFY 결과가 실패인 경우,
* “#ES_RETURN 구성
    lv_text = '(총: ' && lv_count && '건, 성공: ' && '0 건, 실패: ' && lv_count && '건)'.
    es_return-e_status  = zfb01_error.
    es_return-e_message = is_header-ifid && '/' && is_header-if_trc_id && lv_text.

*  “#ET_RETURN 구성
    lt_return = VALUE #( FOR ls_save IN lt_save[]
                       ( VALUE #( BASE CORRESPONDING #( ls_save )
                        ifid       = is_header-ifid
                        if_trc_id  = is_header-if_trc_id
                        e_status   = zfb01_error
                        e_message  = |{ sy-datlo }-{ sy-timlo } RFC FAIL(SAP DB Modify Error).| ) ) ).
*                        e_message  = |{ sy-datum }-{ sy-uzeit } RFC FAIL(SAP DB Modify Error).| ) ) ).

  ENDIF.

  et_return[] = lt_return[].

ENDFUNCTION.
