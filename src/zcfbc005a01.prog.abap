*&---------------------------------------------------------------------*
*& Include          ZFBC2010A01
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
*      IV_NAME           = 'ALV_GRID'
      is_set_event      = VALUE #( button_click          = abap_on
                                   double_click          = abap_on
                                   toolbar               = abap_on
                                   user_command          = abap_on )
      is_button         = VALUE #( select_all            = abap_on
                                   deselect_all          = abap_on )
*      IS_GRID_OPTION    =
*      is_tool_option    = VALUE #( header_height         = 100
*                                   opt_width_val         = abap_off )
*      IRF_CONTAINER     =
    CHANGING
      ct_data           = gt_disp ).
ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_fcat
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      <-- CT_FCAT
*&---------------------------------------------------------------------*
FORM on_set_fcat  USING   "pv_name
                          pt_fcat   TYPE lvc_t_fcat.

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
      WHEN 'STATUS'.        _l_fcat TEXT-001 'X' '1'  'C' '' '' 8  '' ''.
      WHEN 'ZFB_PAY_STAT'.  _l_fcat ''       'X' '2'  'C' '' '' 10  '' ''..
            <ls_fcat>-REF_TABLE = 'ZCFBT2010'.
      WHEN 'TRAN_DATE'.     _l_fcat TEXT-003 'X' '3'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'TRAN_CNT'.      _l_fcat TEXT-004 'X' '4'  ' ' ' ' ' ' 5  ' ' ' '.
      WHEN 'TRAN_SEQ'.      _l_fcat TEXT-005 'X' '5'  ' ' ' ' ' ' 6  ' ' ' '.
      WHEN 'ZFB_PAY_ZUONR'. _l_fcat TEXT-011 'X' '6'  ' ' ' ' ' ' 10  ' ' ' '.

      WHEN 'OUTBANKCD'.     _l_fcat TEXT-012 ''  '7'  'C' ' ' ' ' 8  ' ' 'C700'.
      WHEN 'OUTACCTNO'.     _l_fcat TEXT-013 ''  '8'  ' ' ' ' ' ' 10  ' ' 'C700'.
      WHEN 'OUTAMT'.        _l_fcat TEXT-014 ''  '9'  ' ' ' ' ' ' 10  ' ' 'C700'.
      WHEN 'WAERS'.         _l_fcat ''       ''  '10'  'C' ' ' ' ' 6  ' ' 'C700'.
      WHEN 'CM_CNT'.        _l_fcat TEXT-006 ''  '11'  'C' ' ' ' ' 6  ' ' 'C300'.

      WHEN 'BELNR'.         _l_fcat TEXT-019 ''  '12'  'C' ' ' ' ' 10  ' ' ' '.
      WHEN 'BLART'.         _l_fcat TEXT-018 ''  '13'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'BUDAT'.         _l_fcat ''       ''  '14'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'NETDT'.         _l_fcat TEXT-020 ''  '15'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'LIFNR'.         _l_fcat ''       ''  '16'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'NAME1'.         _l_fcat TEXT-021 ''  '17'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'SGTXT'.         _l_fcat TEXT-022 ''  '18'  ' ' ' ' ' ' 10  ' ' ' '.

      WHEN 'INBANKCD'.      _l_fcat TEXT-015 ''  '19'  'C' ' ' ' ' 5  ' ' 'C500'.
      WHEN 'INACCTNO'.      _l_fcat TEXT-016 ''  '20'  ' ' ' ' ' ' 10  ' ' 'C500'.
      WHEN 'DEPOSITOR'.     _l_fcat TEXT-017 ''  '21'  ' ' ' ' ' ' 20  ' ' 'C500'.
      WHEN 'SEND_DATE'.     _l_fcat TEXT-007 ''  '22'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'SEND_TIME'.     _l_fcat TEXT-008 ''  '23'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'VBLNR'.         _l_fcat TEXT-023 ''  '24'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'AUGBL'.         _l_fcat ''       ''  '25'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'MESSAGE'.       _l_fcat TEXT-010 ''  '26'  ' ' ' ' ' ' 30  ' ' ' '.
      WHEN OTHERS.         <ls_fcat>-tech = abap_on.

    ENDCASE.

    IF <ls_fcat>-datatype = 'CURR'. " zcl_ca_excel_adapter=>ac_curr.
      <ls_fcat>-cfieldname = 'WAERS'.
    ENDIF.

  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_toolbar
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_NAME
*&      --> E_OBJECT
*&      --> E_INTERACTIVE
*&---------------------------------------------------------------------*
FORM on_evt_toolbar  USING    "pv_name
                              prf_object TYPE REF TO cl_alv_event_toolbar_set
                              pv_interactive.

  CASE abap_true.
    WHEN rb_tra.  "이체대상 전송
      APPEND: VALUE stb_button( butn_type = 3 ) TO prf_object->mt_toolbar.
      APPEND: VALUE stb_button( function = 'TRAN'
                                text     = TEXT-bt5    "이체대상 전송
                                icon     = icon_transfer
                               ) TO prf_object->mt_toolbar.

      APPEND: VALUE stb_button( function = 'RESV'
                                text     = TEXT-bt6    "예약이체 전송
                                icon     = icon_bookmark
                               ) TO prf_object->mt_toolbar.

    WHEN rb_dis.
      APPEND: VALUE stb_button( butn_type = 3 ) TO prf_object->mt_toolbar.
**      APPEND: VALUE stb_button( function = 'BOOK'
**                                text     = TEXT-bt1  "출금전표 생성
**                                icon     = icon_booking_ok
**                                ) TO prf_object->mt_toolbar.
*      APPEND: VALUE stb_button( function = 'RECE'
*                                text     = TEXT-bt3  "반제전표 생성
*                                icon     = icon_status_booked
*                                ) TO prf_object->mt_toolbar.

      APPEND: VALUE stb_button( butn_type = 3 ) TO prf_object->mt_toolbar.
**      APPEND: VALUE stb_button( function = 'STOP'
**                                text     = TEXT-bt2  "출금전표 역분개
**                                icon     = icon_booking_stop
**                                ) TO prf_object->mt_toolbar.
*      APPEND: VALUE stb_button( function = 'FBRA'
*                                text     = TEXT-bt4  "재설정및역분개
*                                icon     = icon_status_reverse
*                                ) TO prf_object->mt_toolbar.
  ENDCASE.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_user_command
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_NAME
*&      --> E_UCOMM
*&      --> RV_SKIP
*&---------------------------------------------------------------------*
FORM on_evt_user_command  USING    "pv_name
                                   pv_ucomm
                                   pv_skip.

  DATA lv_chk.
  DATA lv_msg TYPE symsgv.
  DATA lt_index TYPE lvc_t_row.

  CASE pv_ucomm.
    WHEN 'BOOK'.   "출금전표 생성
      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

*B.	선택된 ROW의 출금전표 INITIAL 여부 점검
*i.	출금전표가 생성되어 있는 경우 에러메세지 처리
*ii.  MESSAGE : 선택된 항목 중 전표번호가 생성된 항목이 포함되어 있습니다.
      IF REDUCE i( INIT x = 0 FOR <wa> IN gt_data WHERE ( vblnr <> space ) NEXT x = x + 1 ) > 0.
        lv_chk = abap_true.
        MESSAGE s051 DISPLAY LIKE zfb01_error.
      ENDIF.

      CHECK lv_chk IS INITIAL.
      PERFORM lock_program.

      CHECK gv_exit IS INITIAL.
      PERFORM make_document USING  lt_index..
      grf_grid->get_grid( )->refresh_table_display( ).
      PERFORM umlock_program.

    WHEN 'RECE'.   "반제전표 생성

      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

*B.	선택된 ROW의 반제전표 INITIAL 여부 점검
*i.	반제전표가 생성되어 있는 경우 에러메세지 처리
*ii.  MESSAGE : 선택된 항목 중 전표번호가 생성된 항목이 포함되어 있습니다.
      IF REDUCE i( INIT x = 0 FOR <wa> IN gt_data WHERE ( augbl <> space ) NEXT x = x + 1 ) > 0.
        lv_chk = abap_true.
        MESSAGE s051 DISPLAY LIKE zfb01_error.
      ENDIF.

      CHECK lv_chk IS INITIAL.
      PERFORM lock_program.
      CHECK gv_exit IS INITIAL.

      PERFORM make_fb05_document USING  lt_index.
      PERFORM umlock_program.

    WHEN 'STOP'.   "출금전표 역분개
      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

*B.	선택된 ROW의 반제전표 INITIAL 여부 점검
*i.	출금전표가 생성되어 있는 않은 경우 에러메세지 처리
*ii.  MESSAGE : 선택된 항목 중 전표를 생성할 수 없는 항목이 포함되어 있습니다.
      IF line_exists( gt_data[ vblnr = '' ] ).
        lv_chk = abap_true.
        MESSAGE s052 DISPLAY LIKE zfb01_error.
      ENDIF.

      CHECK lv_chk IS INITIAL.

      PERFORM lock_program.
      CHECK gv_exit IS INITIAL.

      PERFORM make_reverse_document USING  lt_index.
      PERFORM umlock_program.

    WHEN 'FBRA'.   "재설정및역분개

      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

*B.	선택된 ROW의 반제전표 NOT INITIAL 여부 점검
*i.	반제전표가 생성되어 있지 않은 경우 에러메세지 처리
*ii.  MESSAGE : 선택된 항목 중 전표를 생성할 수 없는 항목이 포함되어 있습니다.
      IF line_exists( gt_data[ augbl = '' ] ).
        lv_chk = abap_true.
        MESSAGE s052 DISPLAY LIKE zfb01_error.
      ENDIF.

      CHECK lv_chk IS INITIAL.
      PERFORM lock_program.
      CHECK gv_exit IS INITIAL.

      PERFORM make_fbra_document USING  lt_index.
      PERFORM umlock_program.

    WHEN 'TRAN'.   "이체대상 전송
      PERFORM check_lines USING  lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

      PERFORM validation_data_tran USING gt_data lv_chk.
      CHECK lv_chk IS INITIAL.

      DATA lv_msg_v1 TYPE symsgv.
      lv_msg_v1 = lines( gt_data ).
      CONDENSE lv_msg_v1 NO-GAPS.
      IF ZCL_CA_GRID_TOOL=>popup_to_confirm( grf_grid->get_message_from_class( iv_msgid = 'ZCFB01'
                                                                       iv_msgno = 017
                                                                       iv_msg_v1 = lv_msg_v1 ) ) = zfb01_1.
        PERFORM lock_program.
        CHECK gv_exit IS INITIAL.
        PERFORM append_table USING  lt_index.
        PERFORM umlock_program.
      ENDIF.

    WHEN 'RESV'.   "예약이체 전송
      PERFORM check_lines USING  lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

      PERFORM validation_data_tran USING gt_data lv_chk.
      CHECK lv_chk IS INITIAL.

      lv_msg_v1 = lines( gt_data ).
      CONDENSE lv_msg_v1 NO-GAPS.
      IF ZCL_CA_GRID_TOOL=>popup_to_confirm( grf_grid->get_message_from_class( iv_msgid = 'ZCFB01'
                                                                       iv_msgno = 017
                                                                       iv_msg_v1 = lv_msg_v1 ) ) = zfb01_1.
        PERFORM set_plan_screen.
        CHECK gv_exit IS INITIAL.

        PERFORM lock_program.
        CHECK gv_exit IS INITIAL.
        PERFORM append_table_resv USING lt_index.
        PERFORM umlock_program.
      ENDIF.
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
                                 " pt_html   TYPE w3htmltab
                                  pt_header TYPE zcl_ca_grid_tool=>tt_header.

  pv_exclud_info = abap_on.
  pv_col1_ratio  = '10%'.
  pv_col2_ratio  = '10%'.
  pv_col3_ratio  = '80%'.

  DELETE pt_header WHERE par_name = 'SO_CNT' OR par_name = 'SO_ZLSCH' OR
                         par_name = 'P_BDCMD' OR par_name = 'P_AUTO'.
  DELETE pt_header WHERE par_name = 'RB_TRA' OR par_name = 'RB_DIS'.

***총 출금대상 건수
  DATA(lv_scnt) = lines( gt_disp ).
  APPEND VALUE #( index = lines( pt_header ) + 1 col1 = TEXT-t03 col2 = lv_scnt col3 = '건' ) TO pt_header.

***총 출금대상 금액
  DATA lv_amt TYPE c LENGTH 18.
  DATA(lv_samt) = REDUCE #( INIT outamt = VALUE wogxxx( ) FOR wa IN gt_disp NEXT outamt += wa-outamt  ).
  WRITE lv_samt TO lv_amt CURRENCY 'KRW'.
  APPEND VALUE #( index = lines( pt_header ) + 1 col1 = TEXT-t02 col2 = lv_amt col3 = 'KRW' ) TO pt_header.  "'KRW'

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_layout
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> CS_LAYO
*&---------------------------------------------------------------------*
FORM on_set_layout  CHANGING cs_layo TYPE lvc_s_layo.

  cs_layo-zebra = zfb01_x.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_double_click
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_NAME
*&      --> E_ROW
*&      --> E_COLUMN
*&      --> ES_ROW_NO
*&---------------------------------------------------------------------*
FORM on_evt_double_click  USING    "pv_name
                                   ps_row     TYPE lvc_s_row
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
                        'GJR' FIELD gs_disp-budat(4).
      CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.
    WHEN 'VBLNR'.
      CHECK gs_disp-vblnr IS NOT INITIAL.
      SET PARAMETER ID: 'BLN' FIELD gs_disp-vblnr,
                        'BUK' FIELD pa_bukrs,
                        'GJR' FIELD gs_disp-budat(4).
      CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.
    WHEN 'AUGBL'.
      CHECK gs_disp-augbl IS NOT INITIAL.
      SET PARAMETER ID: 'BLN' FIELD gs_disp-augbl,
                        'BUK' FIELD pa_bukrs,
                        'GJR' FIELD gs_disp-budat(4).
      CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.
    WHEN 'CM_CNT'.  "송장참조 내역/ 합산지급 내역
      DATA : lt_cm TYPE tt_cm.

      CASE zfb01_x.
        WHEN rb_tra.  "이체대상 전송
          "개별지급 대상
          IF gs_disp-zfb_pay_zuonr(1) IN gr_inv.
            LOOP AT gt_ap INTO DATA(ls_cm) WHERE belnr = gs_disp-belnr
                                             AND gjahr = gs_disp-gjahr
                                             AND buzei = gs_disp-buzei.
              IF ls_cm-shkzg = zfb01_s.
                ls_cm-wrbtr = ls_cm-wrbtr * -1.
                ls_cm-dmbtr = ls_cm-dmbtr * -1.
              ENDIF.

              APPEND ls_cm TO lt_cm.  CLEAR ls_cm.
            ENDLOOP.

            "Credit Memo
            CLEAR ls_cm.
            LOOP AT gt_cm INTO ls_cm WHERE rebzg = gs_disp-belnr
                                       AND rebzj = gs_disp-gjahr
                                       AND rebzz = gs_disp-buzei.

              IF ls_cm-shkzg = zfb01_s.
                ls_cm-wrbtr = ls_cm-wrbtr * -1.
                ls_cm-dmbtr = ls_cm-dmbtr * -1.
              ENDIF.

              APPEND ls_cm TO lt_cm.
            ENDLOOP.

          "합산지급 대상
          ELSEIF gs_disp-zfb_pay_zuonr(1) IN gr_col.
            LOOP AT gt_em INTO ls_cm WHERE zuonr = gs_disp-zfb_pay_zuonr.
              IF ls_cm-shkzg = zfb01_s.
                ls_cm-wrbtr = ls_cm-wrbtr * -1.
                ls_cm-dmbtr = ls_cm-dmbtr * -1.
              ENDIF.

              APPEND ls_cm TO lt_cm.  CLEAR ls_cm.
            ENDLOOP.

          ENDIF.

        WHEN rb_dis.  "이력조회

          "ZFBT2011  펌뱅킹 이체 Detail
          LOOP AT gt_2011 INTO DATA(ls_2011) WHERE zfb_pay_zuonr = gs_disp-zfb_pay_zuonr.
            MOVE-CORRESPONDING ls_2011 TO ls_cm.

            IF ls_cm-shkzg = zfb01_s.
              ls_cm-wrbtr = ls_cm-wrbtr * -1.
              ls_cm-dmbtr = ls_cm-dmbtr * -1.
            ENDIF.

            APPEND ls_cm TO lt_cm.  CLEAR ls_cm.
          ENDLOOP.

        WHEN OTHERS.
      ENDCASE.



      TRY.
          cl_salv_table=>factory( IMPORTING
                                    r_salv_table   = DATA(salv_table)
                                  CHANGING
                                    t_table        = lt_cm ).
          DATA(lt_fcat) = cl_salv_controller_metadata=>get_lvc_fieldcatalog(
              r_columns      = salv_table->get_columns( ) " ALV Filter
              r_aggregations = salv_table->get_aggregations( ) " ALV Aggregations
      ).
        CATCH cx_root.
      ENDTRY.

      LOOP AT lt_fcat REFERENCE INTO DATA(lr_fcat).
        CASE lr_fcat->fieldname.
          WHEN 'BUKRS' OR 'GJAHR' OR 'BELNR' OR 'BUZEI'.
            lr_fcat->key = abap_on.
          WHEN 'LIFNR' OR 'BUDAT' OR 'WAERS' OR 'BLART' OR
               'SHKZG' OR 'SGTXT'.
          WHEN 'WRBTR'.
            lr_fcat->do_sum = abap_on.
          WHEN OTHERS.
            lr_fcat->no_out = abap_on.
        ENDCASE.
      ENDLOOP.

      CHECK lt_cm IS NOT INITIAL.

      ZCL_CA_GRID_TOOL=>popup_alv_grid(
        EXPORTING
          iv_title = TEXT-m20
          iv_init  = abap_on
          iv_pos   = '5:100:5:20'
          it_fcat  = lt_fcat
          it_data  = lt_cm
      ).

  ENDCASE.


ENDFORM.
