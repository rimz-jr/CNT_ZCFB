*&---------------------------------------------------------------------*
*& Include          ZCFBC001A01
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

  IF gr_cont IS INITIAL.

    PERFORM set_exclude.
    PERFORM create_object   USING gr_grid .
    PERFORM on_set_layout   USING gs_layo .
    PERFORM set_sort        USING gt_sort  .
    PERFORM on_set_fcat     USING gt_fcat.
    PERFORM on_set_dropdown  .
    PERFORM set_event       USING gr_grid.
    PERFORM display_alv     USING gr_grid gt_disp gt_fcat gt_sort gs_layo.

  ELSE.
    PERFORM on_set_fcat     USING gt_fcat.
    PERFORM refresh_alv_disp.
  ENDIF.
*    PERFORM set_fcat_merge  USING gs_info gt_disp gt_fcat gs_fc_txt.


*  IF grf_grid->get_grid( ) IS NOT BOUND.
*    PERFORM set_alv_grid.
*  ENDIF.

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
*  grf_grid->set_grid_display(
*    EXPORTING
*      is_set_event      = VALUE #( button_click          = abap_on
*                                   user_command          = abap_on
*                                   toolbar               = abap_on )
**     is_button         = VALUE #(  change_toggle = abap_on
**                                   insert_row    = abap_on
**                                   delete_row    = abap_on )
**      IS_GRID_OPTION    =
**      IS_TOOL_OPTION    =
**      IRF_CONTAINER     =
*    CHANGING
*      ct_data           = gt_disp ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_fcat
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      <-- CT_FCAT
*&---------------------------------------------------------------------*
FORM on_set_fcat  USING   pt_fcat   TYPE lvc_t_fcat.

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

    DATA: LRF_SALV TYPE REF TO CL_SALV_TABLE,
          LS_FCAT  TYPE LVC_S_FCAT.

    TRY.
        CL_SALV_TABLE=>FACTORY( IMPORTING R_SALV_TABLE   = LRF_SALV
                                CHANGING  T_TABLE        = gt_disp ).

        pt_fcat = CL_SALV_CONTROLLER_METADATA=>GET_LVC_FIELDCATALOG(
                    R_COLUMNS      = LRF_SALV->GET_COLUMNS( )
                    R_AGGREGATIONS = LRF_SALV->GET_AGGREGATIONS( ) ).
        MODIFY pt_fcat FROM LS_FCAT TRANSPORTING NO_SIGN WHERE NO_SIGN IS NOT INITIAL.
      CATCH CX_ROOT.
        RETURN.
    ENDTRY.




  LOOP AT pt_fcat ASSIGNING FIELD-SYMBOL(<ls_fcat>).
    CASE <ls_fcat>-fieldname.
*      WHEN 'STATUS'.    _l_fcat TEXT-001 'X' '1'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'BUKRS'.    _l_fcat TEXT-002 'X' '1'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'HBKID'.    _l_fcat TEXT-002 'X' '2'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'BANKA'.    _l_fcat TEXT-003 'X' '3'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'HKTID'.    _l_fcat TEXT-002 'X' '4'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'ZFB_BANKN'.    _l_fcat TEXT-005 'X' '5'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'TEXT1'.    _l_fcat TEXT-002 'X' '6'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'WAERS'.    _l_fcat TEXT-002 'X' '7'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'HKONT'.    _l_fcat TEXT-008 'X' '8'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'TXT50'.    _l_fcat TEXT-009 ' ' '9'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'ZHKONT_IN'.    _l_fcat TEXT-010 ' ' '10'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'TXT20_IN'.    _l_fcat TEXT-011 ' ' '11'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'ZHKONT_OUT'.    _l_fcat TEXT-012 ' ' '12'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'TXT20_OUT'.    _l_fcat TEXT-013 ' ' '13'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'ZREMARK'.    _l_fcat TEXT-014 ' ' '14'  'L' ' ' ' ' 8  ' ' ' '.
*      WHEN 'ZFB_POST_TYPE'.    _l_fcat TEXT-015 ' ' '15'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'ZFB_POST_TEXT'.    _l_fcat TEXT-015 ' ' '15'  'C' ' ' ' ' 8  ' ' ' '.<ls_fcat>-drdn_hndl = zca01_3.
*      WHEN 'ZFB_SET_OUTDT'.    _l_fcat TEXT-016 ' ' '16'  'C' ' ' ' ' 8  ' ' ' '. "<ls_fcat>-drdn_hndl = zca01_1.
      WHEN 'ZFB_OUTDT_TEXT'.    _l_fcat TEXT-016 ' ' '16'  'C' ' ' ' ' 8  ' ' ' '.<ls_fcat>-drdn_hndl = zca01_1.
*      WHEN 'ZFB_SET_INDT'.    _l_fcat TEXT-017 ' ' '17'  'C' ' ' ' ' 8  ' ' ' '. "<ls_fcat>-drdn_hndl = zca01_2.
      WHEN 'ZFB_INDT_TEXT'.    _l_fcat TEXT-017 ' ' '17'  'C' ' ' ' ' 8  ' ' ' '.<ls_fcat>-drdn_hndl = zca01_2.
      WHEN 'GSBER'.    _l_fcat TEXT-012 ' ' '18'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'GTEXT'.    _l_fcat TEXT-019 ' ' '19'  'L' ' ' ' ' 8  ' ' ' '.
      WHEN 'VALID_FROM'.    _l_fcat TEXT-020 ' ' '20'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'VALID_TO'.    _l_fcat TEXT-021 ' ' '21'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'ERDAT'.    _l_fcat TEXT-002 ' ' '22'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'ERNAM'.    _l_fcat TEXT-002 ' ' '23'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'AEDAT'.    _l_fcat TEXT-002 ' ' '24'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN 'AENAM'.    _l_fcat TEXT-002 ' ' '25'  'C' ' ' ' ' 8  ' ' ' '.
      WHEN OTHERS.      <ls_fcat>-tech = abap_on.
    ENDCASE.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form ON_EVT_ALV_BUTTON_CLICK
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> EV_NAME
*&      --> ES_COL_ID
*&      --> ES_ROW_NO
*&---------------------------------------------------------------------*
FORM on_evt_alv_button_click  USING    p_es_col_id
                                       p_es_row_no.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_evt_toolbar
*&---------------------------------------------------------------------*
*& JR88
*&---------------------------------------------------------------------*
*&      --> E_OBJECT
*&      --> E_INTERACTIVE
*&---------------------------------------------------------------------*
FORM on_evt_toolbar  USING    prf_object TYPE REF TO cl_alv_event_toolbar_set
                              pv_name  .


***신규/변경/삭제
  APPEND: VALUE stb_button( function = 'CREA'
                            text     = TEXT-bt1
                            icon     = icon_create
                             ) TO prf_object->mt_toolbar.
  APPEND: VALUE stb_button( function = 'CHAN'
                            text     = TEXT-bt2
                            icon     = icon_change
                             ) TO prf_object->mt_toolbar.
  APPEND: VALUE stb_button( function = 'DELE'
                            text     = TEXT-bt3
                            icon     = icon_delete
                            ) TO prf_object->mt_toolbar.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_txt50
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_HKONT
*&      --> RV_TXT50
*&---------------------------------------------------------------------*
FORM get_txt50  USING    pv_hkont
                CHANGING pv_txt50.

  DATA lv_hkont TYPE hkont.
  IF pv_hkont IS NOT INITIAL.
    lv_hkont = |{ pv_hkont ALPHA = IN }|.
    SELECT SINGLE txt50
      FROM skat
      INTO pv_txt50
     WHERE spras = sy-langu
       AND ktopl = gs_t001-ktopl
       AND saknr = lv_hkont.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_txt20
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_HKONT
*&      --> RV_TXT20
*&---------------------------------------------------------------------*
FORM get_txt20  USING    pv_hkont
                CHANGING pv_txt20.

  DATA lv_hkont TYPE hkont.
  IF pv_hkont IS NOT INITIAL.
    lv_hkont = |{ pv_hkont ALPHA = IN }|.
    SELECT SINGLE txt20
      FROM skat
      INTO pv_txt20
     WHERE spras = sy-langu
       AND ktopl = gs_t001-ktopl
       AND saknr = lv_hkont.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_drop_down
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_NAME
*&      --> ET_DROP_DOWN
*&      --> ET_DROP_DOWN_ALIAS
*&---------------------------------------------------------------------*
FORM on_set_drop_down  USING    pt_drop_down        TYPE lvc_t_drop
                                pt_drop_down_alias  TYPE lvc_t_dral.

  PERFORM set_drop_down_list  USING : 'ZDFB_SET_OUTDT' '1' pt_drop_down_alias,
                                      'ZDFB_SET_INDT'  '2' pt_drop_down_alias,
                                      'ZDFB_POST_TEXT' '3' pt_drop_down_alias.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form on_set_layout
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> IV_NAME
*&      --> CS_LAYO
*&---------------------------------------------------------------------*
FORM on_set_layout  USING    cs_layo TYPE lvc_s_layo.

  cs_layo-zebra = zfb01_x.

*  cs_layo = VALUE #(
**                     CWIDTH_OPT = 'A'
**                     COL_OPT    = ABAP_TRUE
**                     CTAB_FNAME = 'CELLTAB'
*                     ZEBRA      = ABAP_TRUE
*                     INFO_FNAME = 'COLOR'
*                     STYLEFNAME = 'CELLTAB'
*                     SEL_MODE   = 'D'
*                     NO_ROWMARK = ABAP_TRUE
*                     ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form CREATE_OBJECT
*&---------------------------------------------------------------------*
FORM create_object  USING  pr_grid TYPE REF TO cl_gui_alv_grid.

  CREATE OBJECT gr_cont TYPE cl_gui_docking_container
    EXPORTING
      repid     = sy-cprog
      dynnr     = sy-dynnr
      side      = cl_gui_docking_container=>dock_at_top
      extension = 10000.

  pr_grid        = NEW #( i_parent = gr_cont ).

  CALL METHOD pr_grid->register_edit_event
    EXPORTING
      i_event_id = cl_gui_alv_grid=>mc_evt_modified.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form SET_EXCLUDE
*&---------------------------------------------------------------------*
FORM set_exclude .

  DATA ls_exclude LIKE LINE OF gt_exclude.

  ls_exclude = cl_gui_alv_grid=>mc_fc_graph.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_insert_row.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_delete_row.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_paste.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_paste_new_row.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_undo.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_cut.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_copy_row.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_copy.  "TEXT COPY
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_loc_append_row.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_refresh.
  APPEND ls_exclude TO gt_exclude.
  ls_exclude = cl_gui_alv_grid=>mc_fc_print.
  APPEND ls_exclude TO gt_exclude.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form SET_SORT
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GT_SORT
*&---------------------------------------------------------------------*
FORM set_sort  USING  pt_sort TYPE lvc_t_sort .

  DATA : ls_sort  LIKE LINE OF gt_sort.

  DEFINE alv_sort.
    CLEAR ls_sort.

    ls_sort-spos      = &1.
    ls_sort-fieldname = &2.
    ls_sort-subtot    = &3.
    ls_sort-down      = &4.

    APPEND ls_sort TO pt_sort.
  END-OF-DEFINITION.

  CLEAR pt_sort  .

*  CASE 'X' .
*    WHEN PA_PRC .
*      ALV_SORT: 1  'BUDAT'  ' ' 'X'  ,
*                2  'KOSTL'  'X'  SPACE,
*                3  'POSID'  'X'  SPACE,
*                4  'LIFNR'  'X'  SPACE,
*                5  'NAME1'  'X'  SPACE.
*    WHEN PA_DSP .
*      ALV_SORT: 1  'BUDAT' ABAP_ON   SPACE ,
*                2  'ICON' ' '    SPACE,
*                3  'BELNR_D'   '' SPACE,
*                4  'BELNR_EMP' ''  SPACE,
*                5  'BELNR_INA' ''  SPACE,
*                6  'BUDAT_S'   ''  SPACE,
*                7  'BELNR'     ' ' SPACE,
*                8  'BELNR_F'   ' '  SPACE,
*                9  'LIFNR'  'X' SPACE,
*                10  'NAME1'  'X' SPACE.
*
*  ENDCASE  .


ENDFORM.

*&---------------------------------------------------------------------*
*& Form DISPLAY_ALV
*&---------------------------------------------------------------------*
FORM display_alv USING sender  TYPE REF TO cl_gui_alv_grid
                       pt_data TYPE STANDARD TABLE
                       pt_fcat TYPE lvc_t_fcat
                       pt_sort TYPE lvc_t_sort
                       ps_layo TYPE lvc_s_layo.

  gs_variant = VALUE #( report   = sy-repid
                        username = sy-uname ).

  gv_save    = 'A'.

  sender->set_table_for_first_display(
   EXPORTING
*     I_BUFFER_ACTIVE               = ABAP_TRUE
     i_bypassing_buffer            = abap_true
     is_layout                     = ps_layo
     is_variant                    = gs_variant
     i_save                        = gv_save
     it_toolbar_excluding          = gt_exclude[]
   CHANGING
     it_outtab                     = pt_data[]
     it_fieldcatalog               = pt_fcat[]
     it_sort                       = pt_sort[]
   EXCEPTIONS
     invalid_parameter_combination = 1
     program_error                 = 2
     too_many_lines                = 3
     OTHERS                        = 4 ).


ENDFORM.
*&---------------------------------------------------------------------*
*& Form SET_EVENT
*&---------------------------------------------------------------------*
FORM set_event USING sender TYPE REF TO cl_gui_alv_grid .

  CHECK gr_event IS NOT BOUND.
  CREATE OBJECT gr_event.

  SET HANDLER: gr_event->handle_user_command FOR sender,
               gr_event->handle_toolbar  FOR sender,
               gr_event->handle_button_click  FOR sender   .
*               gr_event->handle_drop_down for sender .


ENDFORM.
