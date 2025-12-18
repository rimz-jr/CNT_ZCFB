*&---------------------------------------------------------------------*
*& Include          ZFBC1110C01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& DEFINITION lcl_ca_grid_tool
*&---------------------------------------------------------------------*
CLASS lcl_ca_grid_tool DEFINITION INHERITING FROM zcl_ca_grid_tool.
  PUBLIC SECTION.
*    METHODS get_layout                   REDEFINITION.

    METHODS get_banka  IMPORTING iv_banks        TYPE bnka-banks
                                 iv_bankl        TYPE bnka-bankl
                       RETURNING VALUE(rv_banka) TYPE bnka-banka.


  PROTECTED SECTION.
    METHODS on_set_sort                  REDEFINITION.
    METHODS on_set_layout                REDEFINITION.
    METHODS on_set_header_item           REDEFINITION.
    METHODS on_set_fcat                  REDEFINITION.
    METHODS on_evt_user_command          REDEFINITION.
    METHODS on_evt_toolbar               REDEFINITION.
    METHODS on_evt_onf4                  REDEFINITION.
    METHODS on_evt_hotspot_click         REDEFINITION.
    METHODS on_evt_alv_button_click      REDEFINITION.
    METHODS on_set_variant               REDEFINITION.

ENDCLASS.
*&---------------------------------------------------------------------*
*& IMPLEMENTATION lcl_ca_grid_tool
*&---------------------------------------------------------------------*
CLASS lcl_ca_grid_tool IMPLEMENTATION.
*  METHOD get_layout.
*
*    rs_layo-zebra = abap_true.
*    grf_grid->ON_SET_LAYOUT( RECEIVING
*                          rs_layo = rs_layo ).
*
*  ENDMETHOD.
  METHOD get_banka.
    PERFORM get_banka USING iv_banks
                            iv_bankl
                      CHANGING rv_banka.
  ENDMETHOD.
  METHOD on_evt_alv_button_click.
*    PERFORM ON_EVT_ALV_BUTTON_CLICK USING EV_NAME
*                                          ES_COL_ID
*                                          ES_ROW_NO.
  ENDMETHOD.
  METHOD on_evt_hotspot_click.
    PERFORM on_evt_hotspot_click USING e_row_id
                                       e_column_id.
*                                       es_row_no.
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
  METHOD on_set_fcat.
    PERFORM on_set_fcat USING "iv_name
                              ct_fcat.
  ENDMETHOD.
  METHOD on_set_header_item.
    PERFORM on_set_header_item USING "iv_name
                                     ev_col1_ratio
                                     ev_col2_ratio
                                     ev_col3_ratio
                                     ev_exclud_info
                                     "et_html
                                     ct_header.
  ENDMETHOD.
  METHOD on_set_layout.
    PERFORM on_set_layout USING "iv_name
                                cs_layo.
  ENDMETHOD.
  METHOD on_set_sort.
*    PERFORM ON_SET_SORT USING IV_NAME
*                              ET_SORT.
  ENDMETHOD.
  METHOD on_set_variant.
    PERFORM on_set_variant USING "iv_name
                                 cs_variant.
  ENDMETHOD.
  METHOD on_evt_onf4.
*    PERFORM on_evt_onf4 USING ev_name
*                              e_fieldname
*                              cv_fieldvalue
*                              es_row_no
*                              er_event_data
*                              et_bad_cells
*                              e_display
*                              it_field_tab
*                              ip_entry
*                              iv_retfield.
  ENDMETHOD.
ENDCLASS.
