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
                                   data_changed_finished = abap_on
                                   data_changed          = abap_on
                                   double_click          = abap_on
                                   onf4                  = abap_true
                                   toolbar               = abap_on
                                   user_command          = abap_on )
      is_button         = VALUE #( select_all            = abap_on
                                   deselect_all          = abap_on )
      IV_HEAD_HEIGHT    = 150
      IV_WITH_HTML_HEADER = abap_on
      IV_DEFAULT_CHANGE    = ABAP_ON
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
      WHEN 'STATUS'.        _l_fcat TEXT-001 'X' '1'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'ZFB_PAY_STAT'.  _l_fcat ''       'X' '2'  'C' ' ' ' ' 10  ' ' ' '.
      WHEN 'TRAN_DATE'.     _l_fcat TEXT-003 'X' '3'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'TRAN_CNT'.      _l_fcat TEXT-004 'X' '4'  ' ' ' ' ' ' 5  ' ' ' '.
      WHEN 'TRAN_SEQ'.      _l_fcat TEXT-005 'X' '5'  ' ' ' ' ' ' 6  ' ' ' '.
      WHEN 'ZFB_PAY_ZUONR'. _l_fcat TEXT-011 'X' '6'  ' ' ' ' ' ' 10  ' ' ' '.

      WHEN 'OUTBANKCD'.     _l_fcat TEXT-012 ''  '7'  'C' ' ' ' ' 8  ' ' 'C700'.
      WHEN 'OUTACCTNO'.     _l_fcat TEXT-013 ''  '8'  ' ' ' ' ' ' 15  ' ' 'C700'.
      WHEN 'ARRMONEY'.      _l_fcat TEXT-014 ''  '9'  ' ' ' ' ' ' 10  ' ' 'C700'.
      WHEN 'ARRCURRENCY'.   _l_fcat ''       ''  '10' 'C' ' ' ' ' 6  ' ' 'C700'.

      WHEN 'OTH_NAT_CODE'.      _l_fcat TEXT-025 ''  '11'  'C' ' ' ' ' 5  ' ' 'C500'.
      WHEN 'REV_BICCODE'.       _l_fcat TEXT-015 ''  '12'  'C' ' ' ' ' 9  ' ' 'C500'.
      WHEN 'RECEIVERACCOUNT'.   _l_fcat TEXT-016 ''  '13'  ' ' ' ' ' ' 15  ' ' 'C500'.
      WHEN 'LIFNR'.             _l_fcat ''       ''  '14'  ' ' ' ' ' ' 8  ' ' 'C500'.
      WHEN 'NAME1'.             _l_fcat TEXT-021 ''  '15'  ' ' ' ' ' ' 8  ' ' 'C500'.
      WHEN 'RECEIVERADDR1'.
        _l_fcat TEXT-026 ''  '16'  ' ' ' ' ' ' 15  ' ' ' '.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'RECEIVERADDR2'.
        _l_fcat TEXT-033 ''  '17'  ' ' ' ' ' ' 15  ' ' ' '.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'RECEIVERADDR3'.
        _l_fcat TEXT-034 ''  '18'  ' ' ' ' ' ' 15  ' ' ' '.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'FEEGUBUN'.
        _l_fcat TEXT-027 ''  '19'  ' ' ' ' ' ' 5  ' ' ' '.
        <ls_fcat>-f4availabl = zfb01_x.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'SUP_CAU_CODE'.
        _l_fcat TEXT-028 ''  '20'  ' ' ' ' ' ' 5  ' ' ' '.
        <ls_fcat>-f4availabl = zfb01_x.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'ADDINFORM1'.
        _l_fcat TEXT-029 ''  '21'  ' ' ' ' ' ' 15  ' ' ' '.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'SPASS_BANK11'.
        _l_fcat TEXT-030 ''  '22'  ' ' ' ' ' ' 15  ' ' ' '.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'SPASS_BANK21'.
        _l_fcat TEXT-031 ''  '23'  ' ' ' ' ' ' 15  ' ' ' '.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'SPASS_BANK31'.
        _l_fcat TEXT-032 ''  '24'  ' ' ' ' ' ' 15  ' ' ' '.
        <ls_fcat>-edit = COND #( WHEN rb_tra EQ abap_true THEN abap_on ELSE abap_false ).
        <ls_fcat>-emphasize = COND #( WHEN rb_tra EQ abap_true THEN space ELSE 'C500' ).
      WHEN 'CM_CNT'.        _l_fcat TEXT-006 ''  '25'  'C' ' ' ' ' 6  ' ' 'C300'.
      WHEN 'BELNR'.         _l_fcat TEXT-019 ''  '26'  'C' ' ' ' ' 10  ' ' ' '.
      WHEN 'BLART'.         _l_fcat TEXT-018 ''  '27'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'BUDAT'.         _l_fcat ''       ''  '28'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'NETDT'.         _l_fcat TEXT-020 ''  '29'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'SGTXT'.         _l_fcat TEXT-022 ''  '30'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'SEND_DATE'.     _l_fcat TEXT-007 ''  '31'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'SEND_TIME'.     _l_fcat TEXT-008 ''  '32'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'VBLNR'.         _l_fcat TEXT-023 ''  '33'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'AUGBL'.         _l_fcat ''       ''  '34'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'MESSAGE'.       _l_fcat TEXT-010 ''  '35'  ' ' ' ' ' ' 30  ' ' ' '.
      WHEN OTHERS.         <ls_fcat>-tech = abap_on.
    ENDCASE.

    IF <ls_fcat>-datatype = 'CURR' . "zcl_ca_excel_adapter=>ac_curr.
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
      APPEND: VALUE stb_button( function = 'TRAN'
                                text     = TEXT-bt5    "이체대상 전송
                                icon     = icon_transfer
                                QUICKINFO = '이체대상 전송'
                               ) TO prf_object->mt_toolbar.

    WHEN rb_dis.
      APPEND: VALUE stb_button( function = 'BOOK'
                                text     = TEXT-bt1  "출금전표 생성
                                icon     = icon_booking_ok
                                QUICKINFO = '출금전표 생성'
                                ) TO prf_object->mt_toolbar.
      APPEND: VALUE stb_button( function = 'STOP'
                                text     = TEXT-bt2  "출금전표 역분개
                                icon     = icon_booking_stop
                                QUICKINFO = '출금전표 역분개'
                                ) TO prf_object->mt_toolbar.
      APPEND: VALUE stb_button( function = 'RECE'
                                text     = TEXT-bt3  "반제전표 생성
                                icon     = icon_status_booked
                                QUICKINFO = '반제전표 생성'
                                ) TO prf_object->mt_toolbar.
      APPEND: VALUE stb_button( function = 'FBRA'
                                text     = TEXT-bt4  "재설정및역분개
                                icon     = icon_status_reverse
                                QUICKINFO = '재설정및 역분개'
                                ) TO prf_object->mt_toolbar.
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
*ii.  MESSAGE : 선택된 항목 중 출금전표가 생성된 항목이 포함되어 있습니다.
      IF REDUCE i( INIT x = 0 FOR <wa> IN gt_data WHERE ( vblnr <> space ) NEXT x = x + 1 ) > 0.
        lv_chk = abap_true.
        MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m04. "선택된 항목 중 출금전표가 생성된 항목이 포함되어 있습니다
      ENDIF.

      CHECK lv_chk IS INITIAL.
      PERFORM lock_program.

      CHECK gv_exit IS INITIAL.
      PERFORM make_document USING  lt_index..
      grf_grid->get_grid( )->refresh_table_display( ).
      PERFORM umlock_program.

    WHEN 'STOP'.   "출금전표 역분개
      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

*B.	선택된 ROW의 반제전표 INITIAL 여부 점검
*i.	반제전표가 생성되어 있는 경우 에러메세지 처리
*ii.  MESSAGE : 선택된 항목 중 반제전표가 생성된 항목이 포함되어 있습니다.
      IF REDUCE i( INIT x = 0 FOR <wa> IN gt_data WHERE ( augbl <> space ) NEXT x = x + 1 ) > 0.
        lv_chk = abap_true.
        MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m05. "선택된 항목 중 반제전표가 생성된 항목이 포함되어 있습니다
      ENDIF.

      CHECK lv_chk IS INITIAL.

      PERFORM lock_program.
      CHECK gv_exit IS INITIAL.

      PERFORM make_reverse_document USING  lt_index.
      PERFORM umlock_program.

    WHEN 'RECE'.   "반제전표 생성

      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

*B.	선택된 ROW의 반제전표 INITIAL 여부 점검
*i.	반제전표가 생성되어 있는 경우 에러메세지 처리
*ii.  MESSAGE : 선택된 항목 중 반제전표가 생성된 항목이 포함되어 있습니다.
      IF REDUCE i( INIT x = 0 FOR <wa> IN gt_data WHERE ( augbl <> space ) NEXT x = x + 1 ) > 0.
        lv_chk = abap_true.
        MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m05. "선택된 항목 중 반제전표가 생성된 항목이 포함되어 있습니다
      ENDIF.

      CHECK lv_chk IS INITIAL.
      PERFORM lock_program.
      CHECK gv_exit IS INITIAL.

      PERFORM make_fb05_document USING  lt_index.
      PERFORM umlock_program.

    WHEN 'FBRA'.   "재설정및역분개

      PERFORM check_lines USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

*B.	선택된 ROW의 반제전표 NOT INITIAL 여부 점검
*i.	반제전표가 생성되어 있지 않은 경우 에러메세지 처리
*ii.  MESSAGE : 선택된 항목 중 반제전표가 생성되지 않은 항목이 포함되어 있습니다.
      IF line_exists( gt_data[ augbl = '' ] ).
        lv_chk = abap_true.
        MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m06. "선택된 항목 중 반제전표가 생성되지 않은 항목이 포함되어 있습니다.
      ENDIF.

      CHECK lv_chk IS INITIAL.
      PERFORM lock_program.
      CHECK gv_exit IS INITIAL.

      PERFORM make_fbra_document USING  lt_index.
      PERFORM umlock_program.

    WHEN 'TRAN'.   "이체대상 전송
      PERFORM check_lines USING  lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

*      PERFORM validation_data_tran USING gt_data lv_chk.
      PERFORM validation_tran_data USING lt_index lv_chk.
      CHECK lv_chk IS INITIAL.

      DATA lv_msg_v1 TYPE symsgv.
      lv_msg_v1 = lines( gt_data ).
      CONDENSE lv_msg_v1 NO-GAPS.
      IF ZCL_CA_UTIL=>popup_to_confirm( grf_grid->get_message_from_class( iv_msgid = 'ZCFB01'
                                                                       iv_msgno = 017
                                                                       iv_msg_v1 = lv_msg_v1 ) ) = zfb01_1.
        PERFORM lock_program.
        CHECK gv_exit IS INITIAL.
        PERFORM append_table USING  lt_index.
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
                                  "pt_html   TYPE w3htmltab
                                  pt_header TYPE zcl_ca_grid_tool=>tt_header.

  pv_exclud_info = abap_on.
  pv_col1_ratio  = '10%'.
  pv_col2_ratio  = '10%'.
  pv_col3_ratio  = '80%'.

  DELETE pt_header WHERE par_name = 'SO_CNT'  OR par_name = 'SO_ZLSCH' OR
                         par_name = 'P_BDCMD' OR par_name = 'P_AUTO'.
  DELETE pt_header WHERE par_name = 'RB_TRA'  OR par_name = 'RB_DIS'.

***총 출금대상 건수
  DATA(lv_scnt) = lines( gt_disp ).
  APPEND VALUE #( index = lines( pt_header ) + 1 col1 = TEXT-t03 col2 = lv_scnt col3 = '건' ) TO pt_header.

***총 출금대상 금액(통화별)
  DATA : BEGIN OF lt_header OCCURS 0,
           waers TYPE waers,
           amt   TYPE dmbtr,
         END OF lt_header.
  DATA lv_amt TYPE c LENGTH 18.

  LOOP AT gt_disp INTO gs_disp GROUP BY ( waers = gs_disp-waers ) ASSIGNING FIELD-SYMBOL(<fs_disp>) .
    LOOP AT GROUP <fs_disp> ASSIGNING FIELD-SYMBOL(<fs_waers>).
      lt_header-waers = <fs_waers>-waers.
      lt_header-amt = <fs_waers>-outamt.
      COLLECT lt_header.
    ENDLOOP.
  ENDLOOP.

  "right 정렬 확인   html로 그려야 할지도
  SORT lt_header BY amt DESCENDING.
  LOOP AT lt_header.
    DATA(lv_col1) = TEXT-t02 && '(' &&  lt_header-waers && ')'.
    WRITE lt_header-amt TO lv_amt CURRENCY lt_header-waers.
    APPEND VALUE #( index = lines( pt_header ) + 1 col1 = lv_col1 col2 = lv_amt col3 = lt_header-waers ) TO pt_header.
  ENDLOOP.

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

    WHEN 'CM_CNT'.  "송장참조 내역/ 합산지급 내역
      DATA : lt_cm TYPE tt_cm.

      CASE zfb01_x.
        WHEN rb_tra.  "이체대상 전송

          LOOP AT gt_ap INTO DATA(ls_cm) WHERE belnr = gs_disp-belnr
                                           AND gjahr = gs_disp-gjahr
                                           AND buzei = gs_disp-buzei.

            APPEND ls_cm TO lt_cm.  CLEAR ls_cm.
          ENDLOOP.

          "Credit Memo
          CLEAR ls_cm.
          LOOP AT gt_cm INTO ls_cm WHERE rebzg = gs_disp-belnr
                                     AND rebzj = gs_disp-gjahr
                                     AND rebzz = gs_disp-buzei.

            APPEND ls_cm TO lt_cm.
          ENDLOOP.


        WHEN rb_dis.  "이력조회

          "ZFBT2011  펌뱅킹 이체 Detail
          LOOP AT gt_2021 INTO DATA(ls_2021) WHERE zfb_pay_zuonr = gs_disp-zfb_pay_zuonr.
            MOVE-CORRESPONDING ls_2021 TO ls_cm.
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
*&---------------------------------------------------------------------*
*& Form on_evt_onf4
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_NAME
*&      --> E_FIELDNAME
*&      --> ES_ROW_NO
*&      --> ER_EVENT_DATA
*&      --> ET_BAD_CELLS
*&      --> E_DISPLAY
*&      --> IT_FIELD_TAB
*&      --> IP_ENTRY
*&      --> IV_RETFIELD
*&      --> CV_FIELDVALUE
*&---------------------------------------------------------------------*
FORM on_evt_onf4  USING  "pv_name
                           p_fieldname
                           ps_row_no
                           pr_event_data TYPE REF TO cl_alv_event_data
                           pt_bad_cells
                           p_display
                           pt_field_tab
                           pp_entry TYPE REF TO data
                           pv_retfield
                           pv_fieldvalue.

  TYPES : BEGIN OF ty_gubun,
            feegubun LIKE dd07d-domvalue,
            ddtext   LIKE dd07d-ddtext,
          END OF ty_gubun.
  DATA : lt_gubun TYPE TABLE OF ty_gubun.

  TYPES : BEGIN OF ty_master,
            sup_cau_code LIKE zCcat0011-cd_code,
            cd_text      LIKE zCcat0011t-cd_text,
          END OF ty_master.
  DATA : lt_master TYPE TABLE OF ty_master.

  CASE p_fieldname.
    WHEN 'FEEGUBUN'.   "해외은행 수수료 부담자
      DATA(lt_dd07) = ZCL_CA_GRID_TOOL=>get_domain_value( 'ZDFB_FC_FEEGUBUN' ).
      lt_gubun = VALUE #( FOR ls_dd07 IN lt_dd07
                        ( feegubun  = ls_dd07-domvalue_l
                          ddtext    = ls_dd07-ddtext     ) ).

      pv_fieldvalue = ZCL_CA_GRID_TOOL=>f4_help( EXPORTING iv_fname = 'FEEGUBUN'
                                                             it_entry = lt_gubun   ) .

*      pv_fieldvalue = ZCL_CA_UTIL=>f4_help( EXPORTING iv_fname = 'FEEGUBUN'
*                                                             it_entry = lt_gubun
*                                                             it_field_tab = VALUE #( ( fieldname = 'FEEGUBUN' reptext ='FTA' )
*                                                                                     ( fieldname = 'DDTEXT' reptext ='코드' ) ) ).

      pr_event_data->m_event_handled = abap_true.
      grf_grid->get_grid( )->refresh_table_display( is_stable = CONV lvc_s_stbl( 'XX' )
                                                    i_soft_refresh = '' ).

    WHEN 'SUP_CAU_CODE'.   "지급사유코드
      lt_master = VALUE #( FOR ls_master IN gt_master
                         ( sup_cau_code = ls_master-cd_code
                           cd_text      = ls_master-cd_text ) ).

      pv_fieldvalue = ZCL_CA_GRID_TOOL=>f4_help( EXPORTING iv_fname = 'SUP_CAU_CODE' it_entry = lt_master ).

      pr_event_data->m_event_handled = abap_true.
      grf_grid->get_grid( )->refresh_table_display( is_stable = CONV lvc_s_stbl( 'XX' )
                                                    i_soft_refresh = '' ).
  ENDCASE.

ENDFORM.
