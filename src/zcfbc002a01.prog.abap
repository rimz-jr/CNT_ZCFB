*&---------------------------------------------------------------------*
*& Include          ZCFBC002A01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form set_screen
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_screen .

  IF grf_grid->get_grid( ) IS NOT BOUND.
    PERFORM set_alv_grid.
  ELSE.
    grf_grid->get_grid( )->refresh_table_display( ).
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_alv_grid
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_alv_grid .
  grf_grid->set_display(
    EXPORTING
*     IV_NAME             = 'ALV_GRID'
      is_set_event        = VALUE #( toolbar              = abap_on
**                                   button_click          = abap_on
                                     double_click          = abap_on
                                     user_command         = abap_on )
      is_button           = VALUE #( download = abap_on )
      iv_with_html_header = ABAP_OFF
*     IS_GRID_OPTION      =
*     IS_TOOL_OPTION      =
*     IRF_CONTAINER       =
    CHANGING
      ct_data             = gt_disp ).
ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_fcat
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      <-- CT_FCAT
*&---------------------------------------------------------------------*
FORM on_set_fcat  USING    pt_fcat   TYPE lvc_t_fcat.

  DEFINE _l_fcat.
    <ls_fcat>-coltext     = &1.
    <ls_fcat>-key         = &2.
    <ls_fcat>-col_pos     = &3.
    <ls_fcat>-just        = &4.
    <ls_fcat>-no_out      = &5.
    <ls_fcat>-tech        = &6.
    <ls_fcat>-outputlen   = &7.
    <ls_fcat>-edit        = &8.
    <ls_fcat>-emphasize   = &9.
  END-OF-DEFINITION.

  LOOP AT pt_fcat ASSIGNING FIELD-SYMBOL(<ls_fcat>).
    CASE <ls_fcat>-fieldname.
      WHEN 'STATUS'.        _l_fcat TEXT-001 'X' '1'  'C' ' ' ' ' 5   ' ' ' '.
      WHEN 'GUBUN'.         _l_fcat TEXT-018 'X' '2'  'C' ' ' ' ' 5   ' ' ' '.
      WHEN 'BANKCD'.        _l_fcat TEXT-002 'X' '3'  'C' ' ' ' ' 5   ' ' ' '.
      WHEN 'BANKA' .        _l_fcat TEXT-003 'X' '4'  'C' ' ' ' ' 5   ' ' ' '.
      WHEN 'ACCT_NO'.       _l_fcat TEXT-004 'X' '5'  ' ' ' ' ' ' 4   ' ' ' '.  <ls_fcat>-do_sum = zfb01_a.
      WHEN 'ZREMARK'.       _l_fcat TEXT-005 'X' '6'  ' ' ' ' ' ' 20  ' ' ' '.
      WHEN 'CURRCD'.        _l_fcat TEXT-006 'X' '7'  'C' ' ' ' ' 5   ' ' ' '.
      WHEN 'TRAN_DATE'.     _l_fcat TEXT-007 ''  '8'  'C' ' ' ' ' 10  ' ' ' '.
      WHEN 'TRAN_TIME'.     _l_fcat TEXT-008 ''  '9'  'C' ' ' ' ' 6   ' ' ' '.
      WHEN 'JUKYO'.         _l_fcat TEXT-015 ''  '10'  ' ' ' ' ' ' 20  ' ' ' '.
      WHEN 'TRAN_DES'.      _l_fcat TEXT-016 ''  '11' ' ' ' ' ' ' 20  ' ' ' '.
      WHEN 'TRAN_DEP'.      _l_fcat TEXT-017 ''  '12' ' ' ' ' ' ' 20  ' ' ' '.
      WHEN 'IN_BAL'.        _l_fcat TEXT-009 ''  '13' ' ' ' ' ' ' 10  ' ' 'C700'.  <ls_fcat>-do_sum = zfb01_x.
      WHEN 'OUT_BAL'.       _l_fcat TEXT-010 ''  '14' ' ' ' ' ' ' 10  ' ' 'C700'.  <ls_fcat>-do_sum = zfb01_x.
      WHEN 'TRAN_BAL'.      _l_fcat TEXT-011 ''  '15' ' ' ' ' ' ' 10  ' ' 'C500'.
      WHEN 'BELNR'.         _l_fcat TEXT-012 ''  '16' 'C' ' ' ' ' 10  ' ' ' '.
      WHEN 'AUGBL'.         _l_fcat TEXT-013 ''  '17' 'C' ' ' ' ' 10  ' ' ' '.
      WHEN 'MESSAGE'.       _l_fcat TEXT-014 ''  '18' ' ' ' ' ' ' 20  ' ' ' '.
      WHEN OTHERS.         <ls_fcat>-tech = abap_on.

    ENDCASE.

    IF <ls_fcat>-datatype = 'CURR' .
      <ls_fcat>-cfieldname = 'CURRCD'.
    ENDIF.

  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_toolbar
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> E_OBJECT
*&      --> E_INTERACTIVE
*&---------------------------------------------------------------------*
FORM on_evt_toolbar  USING prf_object TYPE REF TO cl_alv_event_toolbar_set
                           pv_interactive.

  APPEND: VALUE stb_button( butn_type = 3 ) TO prf_object->mt_toolbar.

*  APPEND: VALUE stb_button( function = 'POST'
*                            text     = TEXT-bt1  "전표생성
*                            icon     = icon_booking_ok
*                            ) TO prf_object->mt_toolbar.
*
*  APPEND: VALUE stb_button( function = 'REVS'
*                            text     = TEXT-bt2  "전표역분개
*                            icon     = icon_booking_stop
*                            ) TO prf_object->mt_toolbar.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> E_UCOMM
*&      --> RV_SKIP
*&---------------------------------------------------------------------*
FORM on_evt_user_command  USING    pv_ucomm
                                   pv_skip.

  DATA lv_chk.
  DATA lv_msg TYPE symsgv.
  DATA lt_index TYPE lvc_t_row.

  CASE pv_ucomm.
    WHEN 'POST'.   "전표생성
      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

      "B.	선택된 ROW의 출금전표 INITIAL 여부 점검
      "i.	출금전표가 생성되어 있는 경우 에러메세지 처리
      "ii.  MESSAGE : 선택된 항목 중 전표번호가 생성된 항목이 포함되어 있습니다.
      IF REDUCE i( INIT x = 0 FOR <wa> IN gt_data WHERE ( belnr <> space ) NEXT x = x + 1 ) > 0.
        lv_chk = abap_true.
        MESSAGE s051 DISPLAY LIKE zfb01_error.
      ENDIF.

      CHECK lv_chk IS INITIAL.
      PERFORM lock_program.

      CHECK gv_exit IS INITIAL.
      PERFORM make_document USING  lt_index..
      grf_grid->get_grid( )->refresh_table_display( ).
      PERFORM umlock_program.


    WHEN 'REVS'.   "전표역분개
      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

      "B.	선택된 ROW의 입금전표 NOT INITIAL 여부 점검
      "i.	전표가 생성되어 있는 경우 에러메세지 처리
      "ii.  MESSAGE : 선택된 항목 중 전표를 생성할 수 없는 항목이 포함되어 있습니다.
      IF REDUCE i( INIT x = 0 FOR <wa> IN gt_data WHERE ( belnr = space ) NEXT x = x + 1 ) > 0.
        lv_chk = abap_true.
        MESSAGE s052 DISPLAY LIKE zfb01_error.
      ENDIF.

      PERFORM lock_program.
      CHECK gv_exit IS INITIAL.

      PERFORM make_reverse_document USING  lt_index.
      PERFORM umlock_program.

  ENDCASE.

  grf_grid->get_grid( )->refresh_table_display( ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_header_item
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_COL1_RATIO
*&      --> EV_COL2_RATIO
*&      --> EV_COL3_RATIO
*&      --> EV_EXCLUD_INFO
*&      --> ET_HTML
*&      --> CT_HEADER
*&---------------------------------------------------------------------*
FORM on_set_header_item  USING    pv_col1_ratio
                                  pv_col2_ratio
                                  pv_col3_ratio
                                  pv_exclud_info
*                                  pt_html   TYPE w3htmltab
                                  pt_header TYPE zcl_ca_grid_tool=>tt_header.

  pv_exclud_info = abap_on.
  pv_col1_ratio  = '10%'.
  pv_col2_ratio  = '20%'.
  pv_col3_ratio  = '70%'.

*.
  DELETE pt_header WHERE par_name = 'P_BDCMD'.


**. 총 건수
*  DATA(lv_scnt) = lines( gt_disp ).
*  APPEND VALUE #( index = lines( pt_header ) + 1 col1 = '　' ) TO pt_header.
*  APPEND VALUE #( index = lines( pt_header ) + 1 col1 = TEXT-t02 col2 = lv_scnt col3 = '건' ) TO pt_header.
*
***. 총 금액
**  DATA lv_amt TYPE c LENGTH 18.
**  DATA(lv_samt) = REDUCE #( INIT k_totalamount = VALUE wogxxx( ) FOR wa IN gt_disp NEXT k_totalamount += wa-k_totalamount  ).
**  WRITE lv_samt TO lv_amt CURRENCY gs_t001-waers.
**  APPEND VALUE #( index = lines( pt_header ) + 1 col1 = TEXT-t03 col2 = lv_amt col3 = gs_t001-waers ) TO pt_header.  "'KRW'

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_layout
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> CS_LAYO
*&---------------------------------------------------------------------*
FORM on_set_layout  CHANGING cs_layo TYPE lvc_s_layo.

  cs_layo-zebra      = zfb01_x.
  cs_layo-cwidth_opt = zfb01_a.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_double_click
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> E_ROW
*&      --> E_COLUMN
*&      --> ES_ROW_NO
*&---------------------------------------------------------------------*
FORM on_evt_double_click  USING   ps_row     TYPE lvc_s_row
                                   ps_column  TYPE lvc_s_col
                                   ps_row_no.

  CHECK ps_row-rowtype IS INITIAL.

  READ TABLE gt_disp INTO gs_disp INDEX ps_row-index.
  CHECK sy-subrc = 0.
  CASE ps_column.
    WHEN 'BELNR'.
      CHECK gs_disp-belnr IS NOT INITIAL.
      SET PARAMETER ID: 'BLN' FIELD gs_disp-belnr,
                        'BUK' FIELD pa_bukrs,
                        'GJR' FIELD gs_disp-tran_date(4).
      CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.

    WHEN 'AUGBL'.
      CHECK gs_disp-augbl IS NOT INITIAL.
      SET PARAMETER ID: 'BLN' FIELD gs_disp-augbl,
                        'BUK' FIELD pa_bukrs,
                        'GJR' FIELD gs_disp-augdt(4).
      CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.

  ENDCASE.


ENDFORM.
