*&---------------------------------------------------------------------*
*& Include          ZFBC1110A01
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
      is_set_event      = VALUE #( button_click        = abap_on
                                   hotspot_click       = abap_on
                                   toolbar             = abap_on
                                   user_command        = abap_on )
      is_button         = VALUE #( download            = abap_off )
      is_display_option    = VALUE #( i_save              = 'A'
                                   i_default           = abap_on )
      iv_with_html_header        = abap_on
*      iv_with_html_header    = VALUE #( without_header      = abap_on )
*                                   opt_width_val       = abap_on )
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
      WHEN 'STATUS'.   _l_fcat TEXT-001 'X' '1'  'C' ' ' ' ' 8   ' ' ' '.
      WHEN 'LIFNR'.    _l_fcat ''       'X' '2'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'NAME1'.    _l_fcat TEXT-003 'X' '3'  ' ' ' ' ' ' 12  ' ' ' '.
      WHEN 'NETDT'.    _l_fcat TEXT-004 ''  '4'  ' ' ' ' ' ' 8   ' ' 'C700'.
      WHEN 'KIDNO'.    _l_fcat TEXT-002 ''  '5'  ' ' ' ' ' ' 10  ' ' 'C600'.  <ls_fcat>-edit_mask = gv_dtype.
      WHEN 'AUGBL'.    _l_fcat ''       ''  '6'  ' ' ' ' ' ' 10  ' ' 'C600'.  <ls_fcat>-hotspot = abap_true.
      WHEN 'WAERS'.    _l_fcat ''       ''  '7'  'C' ' ' ' ' 6   ' ' ' '.
      WHEN 'WRBTR'.    _l_fcat ''       ''  '8'  'R' ' ' ' ' 18  ' ' ' '.
      WHEN 'DMBTR'.    _l_fcat ''       ''  '9'  'R' ' ' ' ' 18  ' ' ' '.
      WHEN 'ZLSPR'.    _l_fcat ''       ''  '10'  'C' ' ' ' ' 8  ' ' 'C300'.
      WHEN 'ZLSCH'.    _l_fcat ''       ''  '11'  'C' ' ' ' ' 8  ' ' 'C300'.
      WHEN 'ZTERM'.    _l_fcat ''       ''  '12'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'TEXT1'.    _l_fcat TEXT-005 ''  '13'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'BLART'.    _l_fcat ''       ''  '14'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'BUDAT'.    _l_fcat ''       ''  '15'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'BELNR'.    _l_fcat ''       ''  '16'  ' ' ' ' ' ' 12  ' ' ' '. <ls_fcat>-hotspot = abap_true.
      WHEN 'BUZEI'.    _l_fcat ''       ''  '17'  ' ' ' ' ' ' 8  ' ' ' '.
      WHEN 'REBZG'.    _l_fcat ''       ''  '18'  ' ' ' ' ' ' 10  ' ' ' '.  <ls_fcat>-hotspot = abap_true.
      WHEN 'REBZJ'.    _l_fcat ''       ''  '19'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'REBZZ'.    _l_fcat ''       ''  '20'  ' ' ' ' ' ' 5  ' ' ' '.
      WHEN 'HKONT'.    _l_fcat ''       ''  '21'  ' ' ' ' ' ' 10  ' ' ' '.
      WHEN 'TXT20'.    _l_fcat ''       ''  '22'  ' ' ' ' ' ' 20  ' ' ' '.
      WHEN 'SGTXT'.    _l_fcat TEXT-009 ''  '23'  ' ' ' ' ' ' 30  ' ' ' '.
      WHEN 'BVTYP'.    _l_fcat ''       ''  '24'  'C' ' ' ' ' 10  ' ' ' '.
      WHEN 'BANKS'.    _l_fcat ''       ''  '25'  'C' ' ' ' ' 8   ' ' 'C500'.
      WHEN 'BANKL'.    _l_fcat ''       ''  '26'  'C' ' ' ' ' 20  ' ' 'C500'.
      WHEN 'BANKA'.    _l_fcat ''       ''  '27'  ' ' ' ' ' ' 10  ' ' 'C500'.
      WHEN 'ZFB_BANKN'._l_fcat TEXT-006 ''  '28'  ' ' ' ' ' ' 20  ' ' 'C500'.
      WHEN 'KOINH'.    _l_fcat ''       ''  '29'  ' ' ' ' ' ' 20  ' ' 'C500'.
      WHEN 'DEPOSITOR'._l_fcat TEXT-007 ''  '30'  ' ' ' ' ' ' 20  ' ' 'C700'.
      WHEN 'MSG'.      _l_fcat TEXT-008 ''  '31'  ' ' ' ' ' ' 30  ' ' ' '.

      WHEN OTHERS.      <ls_fcat>-tech = abap_on.
    ENDCASE.

    IF <ls_fcat>-datatype = 'CURR' . "zcl_ca_excel_adapter=>ac_curr.
      CASE <ls_fcat>-fieldname.
        WHEN 'DMBTR'.
          <ls_fcat>-currency  = gs_t001-waers.
        WHEN OTHERS.
          <ls_fcat>-cfieldname = 'WAERS'.
      ENDCASE.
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
    WHEN rb_bfe.
      APPEND: VALUE stb_button( function = 'CHAN'
                                text     =  TEXT-bt1  "일괄변경
                                icon     = icon_mass_change_done
                                QUICKINFO = '일괄변경'
                                 ) TO prf_object->mt_toolbar.
      APPEND: VALUE stb_button( function = 'CALL'
                                text     = TEXT-bt2  "예금주명 조회요청
                                icon     = icon_display_more
                                QUICKINFO = '예금주명 조회요청'
                                 ) TO prf_object->mt_toolbar.

*- 예금주명 수신 RFC -> API 변경됨
*      APPEND: VALUE stb_button( function = 'RECE'
*                                text     = TEXT-bt3  "예금주명 수신확인
*                                icon     = icon_status_ok
*                                ) TO prf_object->mt_toolbar.

      APPEND: VALUE stb_button( butn_type = 3 ) TO prf_object->mt_toolbar.

      APPEND: VALUE stb_button( function = 'ALLW'
                                text     = TEXT-bt4  "지급확정
                                icon     = icon_allow
                                QUICKINFO = '지급확정'
                                ) TO prf_object->mt_toolbar.
      APPEND: VALUE stb_button( function = 'REJC'
                                text     = TEXT-bt5  "지급확정 취소
                                icon     = icon_reject
                                QUICKINFO = '지급확정취소'
                                 ) TO prf_object->mt_toolbar.
      APPEND: VALUE stb_button( function = 'PYEXC'
                                text     = TEXT-bt6  "지급제외
                                icon     = icon_workflow_doc_create
                                ) TO prf_object->mt_toolbar.
**      APPEND: VALUE stb_button( function = 'GWRS'
**                                text     = TEXT-bt7  "G/W 승인요청(합산)
**                                icon     = icon_workflow_doc_create
**                                ) TO prf_object->mt_toolbar.
**      APPEND: VALUE stb_button( function = 'DOWN'
**                                text     = TEXT-bt8  "지출계획표 다운로드
**                                icon     = icon_workflow_doc_create
**                                ) TO prf_object->mt_toolbar.
    WHEN rb_aft.


    WHEN OTHERS.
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

  pv_skip = zfb01_x.
*.
  CASE pv_ucomm.
    WHEN 'CHAN'.   "일괄변경
      PERFORM on_evt_user_command_chan.

    WHEN 'CALL'.   "예금주명 조회요청
      PERFORM on_evt_user_command_call.

    WHEN 'ALLW'.   "지급확정
      PERFORM on_evt_user_command_allw.

    WHEN 'REJC'.   "지급확정 취소
      PERFORM on_evt_user_command_rejc.

    WHEN 'GWRQ'.   "G/W 승인요청(개별)  "(U01  로직 구현 필요)
*      PERFORM on_evt_user_command_gwrq.

    WHEN 'GWRS'.   "G/W 승인요청(합산)
      PERFORM on_evt_user_command_gwrs.

    WHEN 'DOWN'.   "지출계획표 다운로드
      PERFORM on_evt_user_command_down.

    WHEN: 'PYEXC'.  "지급제외
      PERFORM ON_EVT_USER_COMMAND_PYEXC.

  ENDCASE.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form ON_EVT_HOTSPOT_CLICK
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_NAME
*&      --> E_ROW_ID
*&      --> E_COLUMN_ID
*&      --> ES_ROW_NO
*&---------------------------------------------------------------------*
FORM on_evt_hotspot_click  USING    p_row_id TYPE lvc_s_row
                                    p_column_id TYPE lvc_s_col.

  CHECK p_row_id-rowtype IS INITIAL.

  READ TABLE gt_disp INTO gs_disp INDEX p_row_id-index.
  CHECK sy-subrc = 0.
  CASE p_column_id-fieldname.
    WHEN 'AUGBL'.
      CHECK gs_disp-augbl IS NOT INITIAL.
      SET PARAMETER ID: 'BLN' FIELD gs_disp-augbl,
                        'BUK' FIELD pa_bukrs,
                        'GJR' FIELD gs_disp-budat(4).
    WHEN 'BELNR'.
      CHECK gs_disp-belnr IS NOT INITIAL.
      SET PARAMETER ID: 'BLN' FIELD gs_disp-belnr,
                        'BUK' FIELD pa_bukrs,
                        'GJR' FIELD gs_disp-budat(4).
      CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.
    WHEN 'REBZG'.
      CHECK gs_disp-rebzg IS NOT INITIAL.
      SET PARAMETER ID: 'BLN' FIELD gs_disp-rebzg,
                        'BUK' FIELD pa_bukrs,
                        'GJR' FIELD gs_disp-rebzj.
      CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.
  ENDCASE.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_layout
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_NAME
*&      --> CS_LAYO
*&---------------------------------------------------------------------*
FORM on_set_layout  USING    "pv_name
                             cs_layo TYPE lvc_s_layo.

  cs_layo-zebra = zfb01_x.
  cs_layo-cwidth_opt = zfb01_a.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_header_item
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_NAME
*&      --> EV_COL1_RATIO
*&      --> EV_COL2_RATIO
*&      --> EV_COL3_RATIO
*&      --> EV_EXCLUD_INFO
*&      --> ET_HTML
*&      --> CT_HEADER
*&---------------------------------------------------------------------*
FORM on_set_header_item  USING   " p_iv_name
                                  p_ev_col1_ratio
                                  p_ev_col2_ratio
                                  p_ev_col3_ratio
                                  p_ev_exclud_info
                                  "p_et_html
                                  ct_header TYPE zcl_ca_grid_tool=>tt_header.

  p_ev_exclud_info = abap_on.
  DELETE ct_header WHERE par_name(3) = 'RB_'.
*  CASE abap_true.
*    WHEN rb_cre.
*      DELETE ct_header WHERE par_name(3) = 'SO_'.
*    WHEN rb_mod.
*      DELETE ct_header WHERE par_name = 'PA_PATH'.
*  ENDCASE.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_variant
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_NAME
*&      --> CS_VARIANT
*&---------------------------------------------------------------------*
FORM on_set_variant  USING   " pv_name
                              ps_variant TYPE disvariant.

**  ps_variant-report  = sy-cprog.
**  ps_variant-variant = '/DEFAULT'.   "pa_vari.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_banka
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_BANKS
*&      --> IV_BANKL
*&      <-- RV_BANKA
*&---------------------------------------------------------------------*
FORM get_banka  USING    pv_banks
                         pv_bankl
                CHANGING pv_banka.

  SELECT SINGLE banka
    FROM bnka
    INTO pv_banka
   WHERE banks = pv_banks
     AND bankl = pv_bankl.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_onf4
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_NAME
*&      --> E_FIELDNAME
*&      --> CV_FIELDVALUE
*&      --> ES_ROW_NO
*&      --> ER_EVENT_DATA
*&      --> ET_BAD_CELLS
*&      --> E_DISPLAY
*&      --> IT_FIELD_TAB
*&      --> IP_ENTRY
*&      --> IV_RETFIELD
*&---------------------------------------------------------------------*
FORM on_evt_onf4  USING    pbv_name
                           pv_fieldname
                           pv_fieldvalue
                           ps_row_no
                           prf_event_data TYPE REF TO cl_alv_event_data
                           pt_bad_cells
                           pv_display
                           pt_field_tab
                           pp_data TYPE REF TO data
                           pv_retfield.

  TRY.
      CASE pv_fieldname.
*        WHEN 'BUKRS'.
**--------------------------------------------------------------------*
*          "직접 서치헬프를 호출해서 처리
**--------------------------------------------------------------------*
*          SELECT FROM t001 FIELDS bukrs, butxt INTO TABLE @DATA(lt_t001).
*
*          pv_fieldvalue = CONV #( zcl_ca_common_util=>f4_help( iv_fname     = 'BUKRS'
*                                                               iv_display   = pv_display
*                                                               it_entry     = lt_t001 ) ).
*
*          prf_event_data->m_event_handled = abap_true.  "직접 처리시엔 스텐다드 서치헬프를 중단 처리
*
        WHEN 'BLART'.
*--------------------------------------------------------------------*
          "엔트리값을 던져서 처리
*--------------------------------------------------------------------*
          SELECT FROM t005t
            FIELDS  *
            INTO TABLE @DATA(lt_land1).

          pp_data = NEW sty_t005t( lt_land1 ).
        WHEN OTHERS.
          "별도 서치헬프 로직처리가 없는경우 스텐다드 서치헬프를 이용하게 됨


      ENDCASE.
    CATCH cx_root.

  ENDTRY.

ENDFORM.
