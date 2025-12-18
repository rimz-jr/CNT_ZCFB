*&---------------------------------------------------------------------*
*& Include          ZCFBC001F01
*&---------------------------------------------------------------------*
*& Form initialization
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM initialization .





ENDFORM.
*&---------------------------------------------------------------------*
*& Form modify_screen
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM modify_screen .

ENDFORM.
*&---------------------------------------------------------------------*
*& Form create_obj
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM create_obj .

  grf_util = NEW zcl_ca_util( ).
  grf_grid = NEW lcl_ca_grid_tool( ).
*  grf_co = NEW zcl_co_common( ).

  IF zcl_ca_util=>process_lock( iv_job = |{ sy-cprog }_{ COND #( WHEN pa_bukrs IS INITIAL THEN '@@' ELSE pa_bukrs ) }| ) IS INITIAL.
*    gv_mode = abap_on.
  ELSE.
    gv_exit = abap_on.
  ENDIF.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_data .

  CLEAR : gt_disp, gt_disp[].
  SELECT a~*, b~gtext, c~banka
    INTO CORRESPONDING FIELDS OF TABLE @gt_disp
    FROM zcfbt0010 AS a LEFT OUTER JOIN tgsbt AS b
                               ON b~spras = @sy-langu
                              AND a~gsber = b~gsber
                       LEFT OUTER JOIN bnka AS c
                               ON a~banks = c~banks
                              AND a~bankl = c~bankl
   WHERE a~bukrs     EQ @pa_bukrs
     AND a~hbkid     IN @so_hbkid
     AND a~hktid     IN @so_hktid
     AND a~zfb_bankn IN @so_bankn
     AND a~hkont     IN @so_hkont
  ORDER BY hbkid, hktid.

  PERFORM processing_data.

  IF gt_disp[] IS NOT INITIAL.
    MESSAGE s004 WITH |{ lines( gt_disp ) }|. "& 건을 조회하였습니다.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form check_authority
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM check_authority .

  zcl_ca_util=>authority_check( EXPORTING iv_bukrs = pa_bukrs
                                       RECEIVING rv_subrc = DATA(lv_subrc) ).
  IF lv_subrc NE 0.
    LEAVE PROGRAM.
  ELSE.
    CLEAR gs_t001.
    SELECT SINGLE *
      FROM t001
      INTO gs_t001
     WHERE bukrs = pa_bukrs.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form processing_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM processing_data .

  DATA lv_domain TYPE domvalue_l .
  DATA lv_outdt_text TYPE ddtext.
  DATA lv_indt_text TYPE ddtext.

  LOOP AT gt_disp ASSIGNING FIELD-SYMBOL(<fs_disp>).

    <fs_disp>-txt50     = grf_grid->get_txt50( EXPORTING iv_hkont = <fs_disp>-hkont ).
    <fs_disp>-txt20_in  = grf_grid->get_txt20( EXPORTING iv_hkont = <fs_disp>-zhkont_in ).
    <fs_disp>-txt20_out = grf_grid->get_txt20( EXPORTING iv_hkont = <fs_disp>-zhkont_out ).

    CLEAR lv_domain.
    lv_domain = <fs_disp>-zfb_post_type.
    lv_outdt_text = grf_grid->get_single_value( EXPORTING iv_name = 'ZDFB_POST_TYPE'
                                                          iv_value = lv_domain ).
    <fs_disp>-zfb_post_text = <fs_disp>-zfb_post_type && lv_outdt_text.

    CLEAR lv_domain.
    lv_domain = <fs_disp>-zfb_set_outdt.
    lv_outdt_text = grf_grid->get_single_value( EXPORTING iv_name = 'ZDFB_SET_OUTDT'
                                                          iv_value = lv_domain ).
    <fs_disp>-zfb_outdt_text = <fs_disp>-zfb_set_outdt && lv_outdt_text.

    CLEAR lv_domain.
    lv_domain = <fs_disp>-zfb_set_indt.
    lv_indt_text = grf_grid->get_single_value( EXPORTING iv_name = 'ZDFB_SET_INDT'
                                                         iv_value = lv_domain ).
    <fs_disp>-zfb_indt_text = <fs_disp>-zfb_set_indt && lv_indt_text.

  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form ON_EVT_USER_COMMAND
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_NAME
*&      --> E_UCOMM
*&      --> RV_SKIP
*&---------------------------------------------------------------------*
FORM on_evt_user_command  USING   pv_ucomm .

  CASE pv_ucomm.
    WHEN 'CREA'.
      PERFORM create_code.


    WHEN 'CHAN'.
      PERFORM change_code.


    WHEN 'DELE'.
      DATA ls_data LIKE gs_data.
      gr_grid->get_selected_rows( IMPORTING et_index_rows = DATA(lt_index) ).

      TRY.
          ls_data = CORRESPONDING #( gt_disp[ lt_index[ 1 ]-index ] ).
        CATCH cx_root.
          MESSAGE s011 DISPLAY LIKE zfb01_warning.  "라인을 선택하세요.
          EXIT.
      ENDTRY.

      IF lines( lt_index ) <> 1.
        MESSAGE s015 DISPLAY LIKE zfb01_warning. EXIT.  "한 건의 데이터만 선택이 가능합니다
      ENDIF.

      IF grf_util->popup_to_confirm( grf_util->get_message_from_class( iv_msgid = 'ZCFB01'
                                                                       iv_msgno = 05 )  "삭제하시겠습니까?
                                                                                     ) = zfb01_1.
        PERFORM delete_item USING ls_data.
      ENDIF.

  ENDCASE.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form create_code
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM create_code .

*  PERFORM confirm_save_before_exit.  확인

  gv_mode = zfb01_new.
  gs_data-bukrs = pa_bukrs.
  gs_data-bukrs_txt = gs_t001-butxt.
  gs_data-valid_from = sy-datum(6) && '01'.
  gs_data-valid_to = zfb01_end_date.                        "99991231

  CALL SCREEN 0200 STARTING AT 1 1.
  CLEAR : gs_data, gv_mode.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form change_code
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM change_code .

*  PERFORM confirm_save_before_exit.

  gv_mode = zfb01_change.

  gr_grid->get_selected_rows( IMPORTING et_index_rows = DATA(lt_index) ).

  TRY.
      gs_data = CORRESPONDING #( gt_disp[ lt_index[ 1 ]-index ] ).
    CATCH cx_root.
      MESSAGE s011 DISPLAY LIKE zfb01_warning.  "라인을 선택하세요.
  ENDTRY.

  IF lines( lt_index ) <> 1.
    MESSAGE s015 DISPLAY LIKE zfb01_warning. EXIT.  "한 건의 데이터만 선택이 가능합니다
  ENDIF.

  CHECK gs_data IS NOT INITIAL.

  CALL SCREEN 0200 STARTING AT 1 1.
  CLEAR : gs_data, gv_mode.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form save_process
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM save_process .

  DATA lv_err TYPE abap_bool.

  IF grf_grid->get_changed_status( ) IS INITIAL.
    MESSAGE s024 DISPLAY LIKE zfb01_warning.  "변경사항이 없습니다.
    EXIT.
  ENDIF.

  PERFORM check_header_data   USING gs_data lv_err.

  CHECK lv_err IS INITIAL.

  CASE gv_mode.
    WHEN zfb01_new.
      PERFORM create_bank_account.
      IF sy-subrc = 0 AND gv_err IS INITIAL.
        INSERT zcfbt0010 FROM @( VALUE #( BASE CORRESPONDING #( gs_save )
                                         erdat = sy-datum
                                         erzet = sy-uzeit
                                         ernam = sy-uname ) ).
      ENDIF.
    WHEN zfb01_change.
      PERFORM change_bank_account.
      IF sy-subrc = 0 AND gv_err IS INITIAL.
        MODIFY zcfbt0010 FROM @( VALUE #( BASE CORRESPONDING #( gs_save )
                                         aedat = sy-datum
                                         aezet = sy-uzeit
                                         aenam = sy-uname ) ).
      ENDIF.
    WHEN OTHERS.
      EXIT.
  ENDCASE.

  IF gv_err IS INITIAL.
    COMMIT WORK AND WAIT.
    grf_grid->set_changed_status( iv_changed = abap_off ).

    PERFORM get_data.

    MESSAGE s028. "저장하였습니다.


*    jr88
*    grf_grid->reassign_grid_data( EXPORTING iv_name = 'ALV_GRID'
*                                   CHANGING ct_data = gt_disp ).

    LEAVE TO SCREEN 0.

  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*&      Module  GET_TEXT  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE get_text INPUT.

  CLEAR gv_edit.
  CASE gs_data-zfb_set_indt.
    WHEN 'I2'.
      gv_edit = zfb01_x.
    WHEN OTHERS.
      CLEAR : gs_data-gsber, gs_data-gtext.
  ENDCASE.

  CLEAR gs_data-gtext.
  CHECK gs_data-gsber IS NOT INITIAL.
  SELECT SINGLE gtext
    INTO gs_data-gtext
    FROM tgsbt
   WHERE spras = sy-langu
     AND gsber = gs_data-gsber.

ENDMODULE.
*&---------------------------------------------------------------------*
*& Form check_header_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GV_MODE
*&      --> LV_ERR
*&---------------------------------------------------------------------*
FORM check_header_data  USING    ps_data TYPE ts_data
                                 pv_err.

*----------------------------------*
* 신규 생성 점검
*----------------------------------*
  IF gv_mode = zfb01_new.
    pv_err = grf_grid->check_required( ps_data-hbkid ).
    pv_err = grf_grid->check_required( ps_data-hktid ).
    pv_err = grf_grid->check_required( ps_data-text1 ).         "내역
    pv_err = grf_grid->check_required( ps_data-zfb_bankn ).     "은행계좌번호
    pv_err = grf_grid->check_required( ps_data-hkont ).         "예금 계정코드
    pv_err = grf_grid->check_required( ps_data-zhkont_in ).     "입금 가계정코드
    pv_err = grf_grid->check_required( ps_data-zhkont_out ).    "출금 가계정코드
    pv_err = grf_grid->check_required( ps_data-zremark ).       "계좌 용도
    pv_err = grf_grid->check_required( ps_data-zfb_post_type ). "입출금 처리 유형
    pv_err = grf_grid->check_required( ps_data-valid_from ).    "계좌사용시작일
    pv_err = grf_grid->check_required( ps_data-valid_to ).      "계좌사용종료일

    IF pv_err IS NOT INITIAL.
      RETURN.
    ENDIF.

*-- 주거래은행(HBKID)
    IF ps_data-hbkid IS NOT INITIAL.
      "에러가 없는 경우, 주거래은행(3) 값을 이용하여 은행명칭 표기 확인
      SELECT SINGLE *
        FROM t012
       WHERE bukrs = @ps_data-bukrs
         AND hbkid = @ps_data-hbkid
        INTO @DATA(ls_t012).
      IF ls_t012-hbkid IS INITIAL.
        pv_err = 'X'.
        MESSAGE i000 WITH TEXT-e02 DISPLAY LIKE zfb01_error.
        "해당 회사코드에 등록되지 않은 주거래은행입니다. 확인해주세요.
      ELSE.
        ps_data-banks = ls_t012-banks.
        ps_data-bankl = ls_t012-bankl.
      ENDIF.
    ENDIF.

*-- 계좌ID(HKTID)
    IF ps_data-hktid IS NOT INITIAL.
      SELECT SINGLE hktid
        FROM t012k
        WHERE bukrs = @ps_data-bukrs
         AND hbkid = @ps_data-hbkid
        AND hktid = @ps_data-hktid
        INTO @DATA(lv_hktid).
      IF sy-subrc = 0.
        pv_err = 'X'.
        MESSAGE i000 WITH TEXT-e03 DISPLAY LIKE zfb01_error.
        "이미 등록된 주거래은행/계좌ID 입니다.
      ELSE.
        "TCURC-WAERS 점검
        SELECT SINGLE waers
          FROM tcurc
          INTO @DATA(lv_waers)
         WHERE waers = @ps_data-hktid(3).
        IF sy-subrc <> 0.
          pv_err = 'X'.
          MESSAGE i000 WITH TEXT-e04 DISPLAY LIKE zfb01_error.
          "계좌ID의 앞 3자리는 통화코드와 동일하게 입력되어야 합니다.
        ELSE.
          IF ps_data-hktid(3) <> ps_data-waers.
            pv_err = 'X'.
            MESSAGE i000 WITH TEXT-e04 DISPLAY LIKE zfb01_error.
            "계좌ID의 앞 3자리는 통화코드와 동일하게 입력되어야 합니다.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

*-- 예금 계정코드
*	ZFBT001-HKONT 에 회사코드 기준으로 동일 예금 계정코드가 기등록 되었는지 점검
    SELECT SINGLE hkont
      FROM zcfbt0010
      INTO @DATA(lv_hkont)
     WHERE bukrs = @ps_data-bukrs
       AND hkont = @ps_data-hkont.
    IF sy-subrc = 0.
      pv_err = 'X'.
      MESSAGE i000 WITH TEXT-e05 DISPLAY LIKE zfb01_error.
      "해당 계정코드는 이미 등록되어 있습니다.
    ENDIF.

*-- 입금 가계정코드 :
* ZFBT001-ZHKONT_IN 에 회사코드 기준으로 동일 입금 가계정코드가 기등록 되었는지 점검
    SELECT SINGLE hkont
      FROM zcfbt0010
      INTO @lv_hkont
     WHERE bukrs = @ps_data-bukrs
       AND hkont = @ps_data-zhkont_in.
    IF sy-subrc = 0.
      pv_err = 'X'.
      MESSAGE i000 WITH TEXT-e05 DISPLAY LIKE zfb01_error.
      "해당 계정코드는 이미 등록되어 있습니다.
    ENDIF.


*-- 출금 가계정코드
* ZFBT001-ZHKONT_OUT 에 회사코드 기준으로 동일 입금 가계정코드가 기등록 되었는지 점검
    SELECT SINGLE hkont
     FROM zcfbt0010
     INTO @lv_hkont
    WHERE bukrs = @ps_data-bukrs
      AND hkont = @ps_data-zhkont_out.
    IF sy-subrc = 0.
      pv_err = 'X'.
      MESSAGE i000 WITH TEXT-e05 DISPLAY LIKE zfb01_error.
      "해당 계정코드는 이미 등록되어 있습니다.
    ENDIF.

*-- 펌뱅킹 출금 상세유형
* 출금 상세유형 기등록 여부 점검
* ※ 신규 계좌로 펌뱅킹 계좌 설정하고자 하는 경우, 기존 등록 계좌정보를
*    미지정으로 먼저 변경 처리 필요 ※
    DATA: lv_bankn TYPE bankn.

*#  ZFB_SET_OUTDT = ‘O1’ 인 경우, 원화 출금계좌 기등록 여부 점검
**은행별 하나씩 등록여부 체크:2025.10.01

    IF ps_data-zfb_set_outdt = 'O1'.
      SELECT SINGLE zfb_bankn INTO @lv_bankn
        FROM zcfbt0010
       WHERE bukrs = @ps_data-bukrs
         AND waers = @gs_t001-waers
         AND zfb_set_outdt = 'O1'
         AND HBKID = @PS_DATA-HBKID
         .
      IF sy-subrc = 0.
        pv_err = 'X'.
        MESSAGE i000 WITH '펌뱅킹 원화 출금계좌(' && lv_bankn && ')는 이미 설정되어 있습니다.'.
      ENDIF.
    ENDIF.


***#  ZFB_SET_OUTDT = ‘O1’ 인 경우, 원화 출금계좌 기등록 여부 점검
**    IF ps_data-zfb_set_outdt = 'O1'.
**      SELECT SINGLE zfb_bankn INTO @lv_bankn
**        FROM zcfbt0010
**       WHERE bukrs = @ps_data-bukrs
**         AND waers = @gs_t001-waers
**         AND zfb_set_outdt = 'O1'.
**      IF sy-subrc = 0.
**        pv_err = 'X'.
**        MESSAGE i000 WITH '펌뱅킹 원화 출금계좌(' && lv_bankn && ')는 이미 설정되어 있습니다.'.
**      ENDIF.
**    ENDIF.


*#  ZFB_SET_OUTDT = ‘O2’ 인 경우, 외화 통화별 출금계좌 기등록 여부 점검
    IF ps_data-zfb_set_outdt = 'O2'.
      SELECT SINGLE zfb_bankn INTO @lv_bankn
        FROM zcfbt0010
       WHERE bukrs = @ps_data-bukrs
         AND waers = @ps_data-waers
         AND zfb_set_outdt = 'O2'.
      IF sy-subrc = 0.
        pv_err = 'X'.
        MESSAGE i000 WITH '펌뱅킹 외화(' && ps_data-waers && ')출금계좌(' && lv_bankn && ')는 이미 설정되어 있습니다.'.
      ENDIF.
    ENDIF.

***펌뱅킹 입금 상세유형 'I2'면 사업영역 필수체크
    PERFORM chk_gsber USING pv_err ps_data-zfb_set_indt  ps_data-gsber.


*----------------------------------*
* 변경  점검
*----------------------------------*
  ELSEIF gv_mode = zfb01_change.
    pv_err = grf_grid->check_required( ps_data-hbkid ).
    pv_err = grf_grid->check_required( ps_data-hktid ).
    pv_err = grf_grid->check_required( ps_data-text1 ).         "내역
    pv_err = grf_grid->check_required( ps_data-zfb_bankn ).     "은행계좌번호
    pv_err = grf_grid->check_required( ps_data-hkont ).         "예금 계정코드
    pv_err = grf_grid->check_required( ps_data-zhkont_in ).     "입금 가계정코드
    pv_err = grf_grid->check_required( ps_data-zhkont_out ).    "출금 가계정코드
    pv_err = grf_grid->check_required( ps_data-zremark ).       "계좌 용도
    pv_err = grf_grid->check_required( ps_data-zfb_post_type ). "입출금 처리 유형
    pv_err = grf_grid->check_required( ps_data-valid_from ).    "계좌사용시작일
    pv_err = grf_grid->check_required( ps_data-valid_to ).      "계좌사용종료일

    IF pv_err IS NOT INITIAL.
      RETURN.
    ENDIF.


*-- 계좌ID(HKTID) / 통화키 점검
    SELECT SINGLE waers
      FROM tcurc
      INTO @lv_waers
     WHERE waers  = @ps_data-hktid(3).
    IF sy-subrc <> 0.
      pv_err = 'X'.
      MESSAGE i000 WITH TEXT-e04 DISPLAY LIKE zfb01_error.
      "계좌ID의 앞 3자리는 통화코드와 동일하게 입력되어야 합니다.
    ELSE.
      IF ps_data-hktid(3) <> ps_data-waers.
        pv_err = 'X'.
        MESSAGE i000 WITH TEXT-e04 DISPLAY LIKE zfb01_error.
        "계좌ID의 앞 3자리는 통화코드와 동일하게 입력되어야 합니다.
      ENDIF.
    ENDIF.

*-- 예금 계정코드
* ZFBT001-HKONT 에 회사코드 기준으로 동일 예금 계정코드가 기등록 되었는지 점검
    SELECT SINGLE hkont
      FROM zcfbt0010
      INTO @lv_hkont
     WHERE bukrs = @ps_data-bukrs
       AND hkont = @ps_data-hkont
       AND hbkid <> @ps_data-hbkid
       AND hktid <> @ps_data-hktid.
    IF sy-subrc = 0.
      pv_err = 'X'.
      MESSAGE i000 WITH TEXT-e05 DISPLAY LIKE zfb01_error.
      "해당 계정코드는 이미 등록되어 있습니다.
    ENDIF.

* 입금 가계정코드
* ZFBT001-ZHKONT_IN 에 회사코드 기준으로 동일 입금 가계정코드가 기등록 되었는지 점검
    SELECT SINGLE hkont
      FROM zcfbt0010
      INTO @lv_hkont
     WHERE bukrs = @ps_data-bukrs
       AND hkont = @ps_data-zhkont_in
       AND hbkid <> @ps_data-hbkid
       AND hktid <> @ps_data-hktid.
    IF sy-subrc = 0.
      pv_err = 'X'.
      MESSAGE i000 WITH TEXT-e05 DISPLAY LIKE zfb01_error.
      "해당 계정코드는 이미 등록되어 있습니다.
    ENDIF.

*-- 출금 가계정코드
* ZFBT001-ZHKONT_OUT 에 회사코드 기준으로 동일 입금 가계정코드가 기등록 되었는지 점검
    SELECT SINGLE hkont
     FROM zcfbt0010
     INTO @lv_hkont
    WHERE bukrs = @ps_data-bukrs
      AND hkont = @ps_data-zhkont_out
      AND hbkid <> @ps_data-hbkid
      AND hktid <> @ps_data-hktid.
    IF sy-subrc = 0.
      pv_err = 'X'.
      MESSAGE i000 WITH TEXT-e05 DISPLAY LIKE zfb01_error.
      "해당 계정코드는 이미 등록되어 있습니다.
    ENDIF.

*-- 펌뱅킹 출금 상세유형:
* 출금 상세유형 기등록 여부 점검
* ※ 펌뱅킹 출금계좌 변경 시, 기존 설정되어 있는 출금계좌가 있는 경우
*      해당 계좌번호에 대해 미지정으로 선행 변경 필요 ※


****은행별 하나씩 등록여부 체크:2025.10.01
**
**    IF ps_data-zfb_set_outdt = 'O1'.
**      SELECT SINGLE zfb_bankn INTO @lv_bankn
**        FROM zcfbt0010
**       WHERE bukrs = @ps_data-bukrs
**         AND waers = @gs_t001-waers
**         AND zfb_set_outdt = 'O1'
**         AND HKTID = @PS_DATA-HKTID
**         .
**      IF sy-subrc = 0.
**        pv_err = 'X'.
**        MESSAGE i000 WITH '펌뱅킹 원화 출금계좌(' && lv_bankn && ')는 이미 설정되어 있습니다.'.
**      ENDIF.
**    ENDIF.



***# ZFB_SET_OUTDT = ‘O1’ 인 경우, 원화 출금계좌 기등록 여부 점검
**    SELECT SINGLE zfb_bankn INTO @lv_bankn
**      FROM zcfbt0010
**     WHERE bukrs = @ps_data-bukrs
**       AND waers = @gs_t001-waers
**       AND zfb_set_outdt = 'O1'
**       AND hbkid <> @gs_data-hbkid
**       AND hktid <> @gs_data-hktid.
**    IF sy-subrc = 0.
**      pv_err = 'X'.
**      MESSAGE i000 WITH '펌뱅킹 원화 출금계좌(' && lv_bankn && ')는 이미 설정되어 있습니다.'.
**    ENDIF.

*# ZFB_SET_OUTDT = ‘O2’ 인 경우, 외화 통화별 출금계좌 기등록 여부 점검
    SELECT SINGLE zfb_bankn INTO @lv_bankn
      FROM zcfbt0010
     WHERE bukrs = @ps_data-bukrs
       AND waers = @ps_data-waers
       AND zfb_set_outdt = 'O2'
       AND hbkid <> @gs_data-hbkid
       AND hktid <> @gs_data-hktid.

    IF sy-subrc = 0.
      pv_err = 'X'.
      MESSAGE i000 WITH '펌뱅킹 외화(' && ps_data-waers && ')출금계좌(' && lv_bankn && ')는 이미 설정되어 있습니다.'.
    ENDIF.


***펌뱅킹 입금 상세유형 'I2'면 사업영역 필수체크
    PERFORM chk_gsber USING pv_err ps_data-zfb_set_indt  ps_data-gsber.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form create_account
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM create_account .

  CLEAR gs_save.
  gs_save = CORRESPONDING #( gs_data ).

*----------------------------------*
* 등록 처리
*----------------------------------*
  DATA: lt_msg      TYPE bapirettab WITH HEADER LINE.
  DATA: lt_amd      TYPE fclm_bam_t_db_amd WITH HEADER LINE,
        lt_amd_t    TYPE fclm_bam_t_db_amd_t WITH HEADER LINE,
        lt_amd_cur  TYPE fclm_bam_t_db_amd_cur WITH HEADER LINE,
        lt_amd_link TYPE fclm_bam_t_aclink2 WITH HEADER LINE.

*--   fclm_bam_t_db_amd
  lt_amd-banks       = gs_save-banks.
  lt_amd-bankl       = gs_save-bankl.
  lt_amd-acc_num     = gs_save-zfb_bankn.
  lt_amd-acc_type_id = '03'.    "예금 계정
  lt_amd-valid_from  = gs_save-valid_from.
  lt_amd-valid_to    = gs_save-valid_to.
  lt_amd-status      = '02'.    "활성
  lt_amd-bukrs       = pa_bukrs.
  lt_amd-beneficial  = gs_t001-butxt.
  APPEND lt_amd. CLEAR lt_amd.

  lt_amd_cur-waers = gs_save-waers.
  APPEND lt_amd_cur. CLEAR lt_amd_cur.

*--   fclm_bam_t_aclink2
  lt_amd_link-bukrs = pa_bukrs.
  lt_amd_link-hbkid = gs_save-hbkid.
  lt_amd_link-hktid = gs_save-hktid.

  lt_amd_link-bankn      = gs_save-zfb_bankn.
*    lt_amd_link-hkont = LS_T012k-hkont.
  lt_amd_link-hkont      = gs_save-hkont.
  lt_amd_link-valid_from = gs_save-valid_from.
  lt_amd_link-valid_to   = gs_save-valid_to.
  APPEND lt_amd_link. CLEAR lt_amd_link.

  CLEAR: lt_msg, lt_msg[].
  CALL FUNCTION 'FCLM_BAM_ACCOUNT_CREATE'
    EXPORTING
      it_db_amd      = lt_amd[]
      it_db_amd_t    = lt_amd_t[]
      it_db_amd_cur  = lt_amd_cur[]
      it_db_ac_link2 = lt_amd_link[]
      is_commit      = 'X'
    IMPORTING
      et_msg         = lt_msg[]
    EXCEPTIONS
      failed         = 1
      cx_uuid_error  = 2
      OTHERS         = 3.
  IF sy-subrc <> 0.
    READ TABLE lt_msg WITH KEY type = 'E'.
    CONCATENATE lt_msg-message_v1 lt_msg-message_v2 lt_msg-message_v3 lt_msg-message_v4
           INTO lt_msg-message.
    gv_err = zfb01_error.
  ELSE.
    READ TABLE lt_msg WITH KEY type = 'E'.
    IF sy-subrc = 0.

      DATA lv_msg(50).
      CALL FUNCTION 'FORMAT_MESSAGE'
        EXPORTING
          id        = lt_msg-id
*         LANG      = '-D'
          no        = lt_msg-number
          v1        = lt_msg-message_v1
          v2        = lt_msg-message_v2
          v3        = lt_msg-message_v3
          v4        = lt_msg-message_v4
        IMPORTING
          msg       = lv_msg
        EXCEPTIONS
          not_found = 1
          OTHERS    = 2.
      gv_err = zfb01_error.
      MESSAGE s000 DISPLAY LIKE zfb01_error WITH lv_msg.
    ELSE.
      COMMIT WORK AND WAIT.
    ENDIF.
  ENDIF.


*3.	LT_MSG ‘E’ 여부 점검 후 ‘E’가 있는 경우, 메시지를 조합하여 팝업 메시지 처리
*4.	에러가 없는 경우zcfbt0010 에 INSERT 처리 한다.(Dump 발생되지 않도록 Try 구문 처리 필요)

ENDFORM.
*&---------------------------------------------------------------------*
*& Form delete_item
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM delete_item USING ps_data TYPE ts_data.

  DATA: lv_acc LIKE fclm_bam_amd-acc_num,
        lt_id  TYPE fclm_bam_t_acc_id WITH HEADER LINE.

  lv_acc = ps_data-zfb_bankn.

**  "[EnDB] 계좌번호 암호화
**  CALL FUNCTION 'CONVERSION_EXIT_ZNE02_INPUT'
**    EXPORTING
**      input  = lv_acc
**    IMPORTING
**      output = lv_acc.

*  "[EnDB] 계좌번호 복호화
*  CALL FUNCTION 'CONVERSION_EXIT_ZNE02_OUTPUT'
*    EXPORTING
*      input  = lv_acc
*    IMPORTING
*      output = lv_acc.

*.
  SELECT SINGLE *
    FROM t012
    INTO ls_t012
   WHERE bukrs = ps_data-bukrs
     AND hbkid = ps_data-hbkid.
  IF sy-subrc = 0.
    CLEAR: lt_id, lt_id[].
    SELECT acc_id INTO TABLE lt_id
      FROM fclm_bam_amd
     WHERE bukrs = ps_data-bukrs
       AND banks = ls_t012-banks
       AND bankl = ls_t012-bankl
       AND acc_num = lv_acc
       AND deleted_flag = space.
    APPEND lt_id. CLEAR lt_id.

    IF sy-subrc = 0.
      CALL FUNCTION 'FCLM_BAM_DELETE_ACCOUNT'
        EXPORTING
          it_acc_id = lt_id[].
      IF sy-subrc = 0.
        COMMIT WORK AND WAIT.

        DELETE FROM zcfbt0010 WHERE bukrs = ps_data-bukrs
                               AND banks = ps_data-banks
                               AND bankl = ps_data-bankl
                               AND hbkid = ps_data-hbkid
                               AND hktid = ps_data-hktid.
        IF sy-subrc = 0.
          COMMIT WORK AND WAIT.
          grf_grid->set_changed_status( iv_changed = abap_off ).
          PERFORM get_data.

          "그리드 refresh   -  jr88
          PERFORM refresh_alv_disp.

        ELSE.
          MESSAGE i000 WITH TEXT-008.  "펌뱅킹 계좌정보 삭제 처리 중 오류가 발생되었습니다.
        ENDIF.
      ELSE.
        MESSAGE i000 WITH TEXT-008.  "펌뱅킹 계좌정보 삭제 처리 중 오류가 발생되었습니다.
      ENDIF.
    ENDIF.
  ENDIF.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form create_bank_account
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM create_bank_account .

  DATA lv_msg(50).
*
  CLEAR gs_save.
  gs_save = CORRESPONDING #( gs_data ).

*----------------------------------*
* 등록 처리
*----------------------------------*
  DATA: lt_msg      TYPE bapirettab WITH HEADER LINE.
  DATA: lt_amd      TYPE fclm_bam_t_db_amd WITH HEADER LINE,
        lt_amd_t    TYPE fclm_bam_t_db_amd_t WITH HEADER LINE,
        lt_amd_cur  TYPE fclm_bam_t_db_amd_cur WITH HEADER LINE,
        lt_amd_link TYPE fclm_bam_t_aclink2 WITH HEADER LINE.
  DATA: ls_t012     TYPE t012.

*--   T012 Check
  SELECT SINGLE * FROM t012
    INTO ls_t012
   WHERE bukrs = pa_bukrs
     AND hbkid = gs_save-hbkid.

  CHECK sy-subrc = 0.

*--   fclm_bam_t_db_amd
  MOVE-CORRESPONDING ls_t012 TO lt_amd.
*  lt_amd-banks       = gs_save-banks.
*  lt_amd-bankl       = gs_save-bankl.
  lt_amd-acc_num     = gs_save-zfb_bankn.   "
  lt_amd-acc_type_id = '01'.    "예금 계정
  lt_amd-valid_from  = gs_save-valid_from.
  lt_amd-valid_to    = gs_save-valid_to.
  lt_amd-status      = '02'.    "활성
  lt_amd-bukrs       = pa_bukrs.
  lt_amd-beneficial  = gs_t001-butxt.
  APPEND lt_amd. CLEAR lt_amd.

*--   fclm_bam_t_db_amd_t
  lt_amd_t-mandt       = sy-mandt.
  lt_amd_t-langu       = sy-langu.
  lt_amd_t-description = gs_save-text1.
  APPEND lt_amd_t. CLEAR lt_amd_t.

*--   fclm_bam_t_db_amd_cur
  lt_amd_cur-mandt   = sy-mandt.
  lt_amd_cur-waers   = gs_save-waers.
  APPEND lt_amd_cur. CLEAR lt_amd_cur.

*--   fclm_bam_t_aclink2
  lt_amd_link-mandt      = sy-mandt.
  lt_amd_link-bukrs      = pa_bukrs.
  lt_amd_link-hbkid      = gs_save-hbkid.
  lt_amd_link-hktid      = to_upper( gs_save-hktid ).
  lt_amd_link-bankn      = gs_save-zfb_bankn.

**  "[EnDB] 계좌번호 암호화
**  CALL FUNCTION 'CONVERSION_EXIT_ZNE02_INPUT'
**    EXPORTING
**      input  = lt_amd_link-bankn
**    IMPORTING
**      output = lt_amd_link-bankn.

  lt_amd_link-hkont      = |{ gs_save-hkont ALPHA = IN }|.
  lt_amd_link-valid_from = gs_save-valid_from.
  lt_amd_link-valid_to   = gs_save-valid_to.
*  lt_amd_link-guid       = cl_system_uuid=>create_uuid_c32_static( ).
  APPEND lt_amd_link. CLEAR lt_amd_link.

*--  CREATE 처리
  CLEAR: lt_msg, lt_msg[].
  CALL FUNCTION 'FCLM_BAM_ACCOUNT_CREATE'
    EXPORTING
      it_db_amd      = lt_amd[]
      it_db_amd_t    = lt_amd_t[]
      it_db_amd_cur  = lt_amd_cur[]
      it_db_ac_link2 = lt_amd_link[]
      is_commit      = 'X'
      iv_skipappproc = 'X'
      is_t012        = ls_t012
    IMPORTING
      et_msg         = lt_msg[]
    EXCEPTIONS
      failed         = 1
      cx_uuid_error  = 2
      OTHERS         = 3.

  IF sy-subrc <> 0.
    READ TABLE lt_msg WITH KEY type = 'E'.
    CONCATENATE lt_msg-message_v1 lt_msg-message_v2 lt_msg-message_v3 lt_msg-message_v4
           INTO lt_msg-message.
    gv_err = zfb01_error.
  ELSE.
    READ TABLE lt_msg WITH KEY type = 'E'.
    IF sy-subrc = 0.
      CALL FUNCTION 'FORMAT_MESSAGE'
        EXPORTING
          id        = lt_msg-id
*         LANG      = '-D'
          no        = lt_msg-number
          v1        = lt_msg-message_v1
          v2        = lt_msg-message_v2
          v3        = lt_msg-message_v3
          v4        = lt_msg-message_v4
        IMPORTING
          msg       = lv_msg
        EXCEPTIONS
          not_found = 1
          OTHERS    = 2.
      gv_err = zfb01_error.
      MESSAGE s000 DISPLAY LIKE zfb01_info WITH lv_msg.
    ELSE.
      COMMIT WORK AND WAIT.
    ENDIF.
  ENDIF.

*4.	에러가 없는 경우zcfbt0010 에 INSERT 처리 한다.(Dump 발생되지 않도록 Try 구문 처리 필요)


ENDFORM.
*&---------------------------------------------------------------------*
*& Form change_bank_account
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM change_bank_account .

  DATA lv_chg TYPE char1.
  DATA ls_zcfbt0010 TYPE zcfbt0010.

*-- 거래은행 관련 데이터 변경 여부 점검
  CLEAR gs_save.
  gs_save = CORRESPONDING #( gs_data ).

  SELECT SINGLE * INTO ls_zcfbt0010
    FROM zcfbt0010
   WHERE bukrs = gs_save-bukrs
     AND bankl = gs_save-bankl
     AND hbkid = gs_save-hbkid
     AND hktid = gs_save-hktid.

  IF sy-subrc = 0.
    IF gs_save-zfb_bankn <> ls_zcfbt0010-zfb_bankn.
      lv_chg = 'X'.
    ENDIF.

    IF gs_save-hkont <> ls_zcfbt0010-hkont.
      lv_chg = 'X'.
    ENDIF.

    IF gs_save-text1 <> ls_zcfbt0010-text1.
      lv_chg = 'X'.
    ENDIF.
  ENDIF.


*-- 거래은행 관련 정보의 변경이 있는 경우에만 BAM 삭제 후 재등록
  IF lv_chg IS NOT INITIAL.
    PERFORM delete_bank_account.
    PERFORM create_bank_account.
  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form delete_bank_account
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM delete_bank_account .

  CLEAR gs_save.
  gs_save = CORRESPONDING #( gs_data ).

*----------------------------------*
* 삭제 처리
*----------------------------------*
  DATA: lv_acc LIKE fclm_bam_amd-acc_num,
        lt_id  TYPE fclm_bam_t_acc_id WITH HEADER LINE.

  DATA: ls_t012   TYPE t012.
  DATA: ls_t012k     TYPE t012k,
        ls_t012k_old TYPE t012k,
        ls_t012t     TYPE t012t.
  DATA: lv_err(1).


*-- 삭제 대상 데이터 지정
  SELECT SINGLE * INTO ls_t012k_old
    FROM t012k
   WHERE bukrs = gs_save-bukrs
     AND hbkid = gs_save-hbkid
     AND hktid = gs_save-hktid.

*-- 삭제 처리
  IF sy-subrc = 0.
    "거래은행 추출
    SELECT SINGLE * INTO ls_t012
      FROM t012
     WHERE bukrs = ls_t012k_old-bukrs
       AND hbkid = ls_t012k_old-hbkid.

    IF sy-subrc = 0.
      "삭제 대상 Bank Account 지정
      CLEAR: lt_id, lt_id[].
      SELECT acc_id INTO TABLE lt_id
                    FROM fclm_bam_amd
                   WHERE banks        = ls_t012-banks
                     AND bankl        = ls_t012-bankl
                     AND acc_num      = ls_t012k_old-bankn
                     AND deleted_flag = space.
      APPEND lt_id. CLEAR lt_id.

      IF sy-subrc = 0.
        CALL FUNCTION 'FCLM_BAM_DELETE_ACCOUNT'
          EXPORTING
            it_acc_id = lt_id[].

        IF sy-subrc = 0.
          COMMIT WORK AND WAIT.
        ELSE.
          ROLLBACK WORK.
          gv_err = zfb01_error.
          MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-e06.
          "은행계좌 변경 작업 중 오류가 발생되었습니다. 시스템관리자에게 문의해주세요.
        ENDIF.
      ENDIF.
    ENDIF.

  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_drop_down_list
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> P_
*&      --> P_
*&      --> PT_DROP_DOWN_ALIAS
*&---------------------------------------------------------------------*
FORM set_drop_down_list  USING    pv_dname
                                  pv_handle
                                  pt_drop_down_alias TYPE lvc_t_dral.

  DATA: lt_dd07v    TYPE TABLE OF dd07v.

  CALL FUNCTION 'GET_DOMAENENVALUE'
    EXPORTING
      dname           = pv_dname
    TABLES
      i_dd07v_tab     = lt_dd07v
    EXCEPTIONS
      illegal_value   = 1
      no_domain_found = 2
      no_values_found = 3
      OTHERS          = 4.

  APPEND LINES OF VALUE lvc_t_dral( FOR wa IN lt_dd07v
                                  ( handle    = pv_handle
                                    int_value = wa-domvalue_l
                                    value     = wa-ddtext ) ) TO pt_drop_down_alias.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_single_value
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_NAME
*&      --> ID_VALUE
*&      <-- RS_DD07V
*&---------------------------------------------------------------------*
FORM get_single_value  USING    pv_name
                                pv_value
                       CHANGING pv_dd07v_ddtext.

  SELECT SINGLE ddtext
    FROM dd07v
    INTO pv_dd07v_ddtext
   WHERE domname = pv_name
     AND ddlanguage = sy-langu
     AND domvalue_l = pv_value.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form chk_gsber
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> PS_DATA_ZFB_SET_INDT
*&      --> PS_DATA_GSBER
*&---------------------------------------------------------------------*
FORM chk_gsber  USING    pv_err
                         pv_zfb_set_indt
                         pv_data_gsber.

  IF pv_zfb_set_indt = 'I2' AND pv_data_gsber IS INITIAL.
    pv_err = zfb01_error.
    MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-e08. "펌뱅킹 입금 상세유형 = 'I2' 인 경우, 사업영역은 필수입니다.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form confirm_save_before_exit
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM confirm_save_before_exit .

  IF grf_grid->get_changed_status( ) IS INITIAL.
    EXIT.
  ENDIF.

  IF grf_util->popup_to_confirm( iv_text1 = grf_util->get_message_from_class( iv_msgid = 'ZCFB01' iv_msgno = 26 )  "변경된 데이터가 있습니다.
                                 iv_text2 = grf_util->get_message_from_class( iv_msgid = 'ZCFB01' iv_msgno = 27 )  "저장하시겠습니까?
                                  ) = zfb01_1.
    PERFORM save_process.
    REJECT.
  ELSE.
    grf_grid->set_changed_status( iv_changed = abap_off ).
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form REFRESH_ALV_DISP  - jr88
*&---------------------------------------------------------------------*
FORM refresh_alv_disp .

  DATA: lr_grid TYPE REF TO cl_gui_alv_grid,
        ls_layo TYPE lvc_s_layo,
        lt_fcat TYPE lvc_t_fcat.

  CLEAR: lr_grid,ls_layo,lt_fcat.

  lr_grid = GR_grid.
  ls_layo = gs_layo.
  lt_fcat = gt_fcat.

  DATA(ls_stbl) = VALUE lvc_s_stbl( row = abap_true col = abap_true ).

  lr_grid->set_frontend_fieldcatalog( it_fieldcatalog = lt_fcat ).

  CALL METHOD lr_grid->set_frontend_layout
    EXPORTING
      is_layout = ls_layo.

  CALL METHOD lr_grid->refresh_table_display
    EXPORTING
      is_stable      = ls_stbl
      i_soft_refresh = space.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_dropdown
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM on_set_dropdown .

  DATA: lt_drop_down       TYPE lvc_t_drop,
        lt_drop_down_alias TYPE lvc_t_dral.

  PERFORM  on_set_drop_down USING  lt_drop_down lt_drop_down_alias .

  gr_GRID->set_drop_down_table( it_drop_down       = lt_drop_down
                                 it_drop_down_alias = lt_drop_down_alias ).


ENDFORM.
