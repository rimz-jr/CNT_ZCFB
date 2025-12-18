*&---------------------------------------------------------------------*
*& Include          ZFBC2010C01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& DEFINITION lcl_ca_grid_tool
*&---------------------------------------------------------------------*
CLASS lcl_ca_grid_tool DEFINITION INHERITING FROM zcl_ca_grid_tool.
  PROTECTED SECTION.
    METHODS on_set_layout                REDEFINITION.
    METHODS on_set_header_item           REDEFINITION.
    METHODS on_set_fcat                  REDEFINITION.
    METHODS on_exclude_std_toolbar       REDEFINITION.
    METHODS on_evt_data_changed_finished REDEFINITION.
    METHODS on_evt_data_changed_by_cell  REDEFINITION.
    METHODS on_evt_data_changed          REDEFINITION.
    METHODS on_evt_user_command          REDEFINITION.
    METHODS on_evt_toolbar               REDEFINITION.
    METHODS on_evt_double_click          REDEFINITION.
    METHODS on_evt_alv_button_click      REDEFINITION.
    METHODS on_set_f4_fields             REDEFINITION.
    METHODS on_evt_onf4                  REDEFINITION.
ENDCLASS.
*&---------------------------------------------------------------------*
*& IMPLEMENTATION lcl_ca_grid_tool
*&---------------------------------------------------------------------*
CLASS lcl_ca_grid_tool IMPLEMENTATION.
  METHOD on_evt_data_changed_finished.
*    PERFORM on_evt_data_changed_finished USING ev_name
*                                               e_modified
*                                               et_good_cells.
  ENDMETHOD.
  METHOD on_evt_data_changed_by_cell.
*    PERFORM on_evt_data_changed_by_cell USING ev_name
*                                              er_data_changed
*                                              e_row
*                                              e_s_modi
*                                              e_value
*                                              i_err_flg
*                                              i_err_msg.
  ENDMETHOD.
  METHOD on_evt_data_changed.
*    PERFORM on_evt_data_changed USING ev_name
*                                      er_data_changed
*                                      e_onf4
*                                      e_onf4_before
*                                      e_onf4_after
*                                      e_ucomm.
  ENDMETHOD.
  METHOD on_evt_alv_button_click.
*    PERFORM ON_EVT_ALV_BUTTON_CLICK USING EV_NAME
*                                          ES_COL_ID
*                                          ES_ROW_NO.
  ENDMETHOD.
  METHOD on_evt_double_click.
    PERFORM on_evt_double_click USING "ev_name
                                      e_row
                                      e_column
                                      es_row_no.
  ENDMETHOD.
  METHOD on_evt_toolbar.
    PERFORM on_evt_toolbar USING "ev_name
                                 e_object
                                 e_interactive.
  ENDMETHOD.
  METHOD on_evt_user_command.
    PERFORM on_evt_user_command USING "ev_name
                                      e_ucomm
                                      rv_skip.
  ENDMETHOD.
  METHOD on_exclude_std_toolbar.
*    PERFORM ON_EXCLUDE_STD_TOOLBAR USING IV_NAME
*                                         CT_EXCLUD_TOOLBAR.
  ENDMETHOD.
  METHOD on_set_fcat.
    PERFORM on_set_fcat USING "iv_name
                              ct_fcat.
  ENDMETHOD.
  METHOD on_set_header_item.
    PERFORM on_set_header_item USING ev_col1_ratio
                                     ev_col2_ratio
                                     ev_col3_ratio
                                     ev_exclud_info
                                     "et_html
                                     ct_header.
  ENDMETHOD.
  METHOD on_set_layout.
    PERFORM on_set_layout USING cs_layo.
  ENDMETHOD.
  METHOD on_set_f4_fields.
    rt_f4_fields = VALUE #( ( fieldname = 'FEEGUBUN'
                              register  = abap_on )
                            ( fieldname = 'SUP_CAU_CODE'
                              register  = abap_on ) ).
  ENDMETHOD.
  METHOD on_evt_onf4.
    PERFORM on_evt_onf4 USING "ev_name
                              e_fieldname
                              es_row_no
                              er_event_data
                              et_bad_cells
                              e_display
                              it_field_tab
                              ip_entry
                              iv_retfield
                              E_fieldvalue.
  ENDMETHOD.
ENDCLASS.
