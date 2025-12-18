*&---------------------------------------------------------------------*
*& Include          ZCFBC003C01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& DEFINITION lcl_ca_grid_tool
*&---------------------------------------------------------------------*
CLASS lcl_ca_grid_tool DEFINITION INHERITING FROM zcl_ca_grid_tool.
  PROTECTED SECTION.
    METHODS on_set_layout                REDEFINITION.
    METHODS on_set_header_item           REDEFINITION.
    METHODS on_set_fcat                  REDEFINITION.
*    METHODS on_command_download          REDEFINITION.
ENDCLASS.
*&---------------------------------------------------------------------*
*& IMPLEMENTATION lcl_ca_grid_tool
*&---------------------------------------------------------------------*
CLASS lcl_ca_grid_tool IMPLEMENTATION.
*  METHOD on_command_download.
**    PERFORM ON_COMMAND_DOWNLOAD USING IV_NAME
**                                      IT_DATA
**                                      CV_FILE_NAME
**                                      CV_DISP_HEADER
**                                      CV_CONVERT
**                                      CV_WITH_COLOR
**                                      CV_WITH_ICON
**                                      CT_MERGE
**                                      CT_FCAT
**                                      CS_LAYO
**                                      RV_SKIP.
*  ENDMETHOD.
  METHOD on_set_fcat.
    PERFORM on_set_fcat USING "  iv_name
                              ct_fcat.
  ENDMETHOD.
  METHOD on_set_header_item.
*    PERFORM ON_SET_HEADER_ITEM USING " IV_NAME
*                                     EV_COL1_RATIO
*                                     EV_COL2_RATIO
*                                     EV_COL3_RATIO
*                                     EV_EXCLUD_INFO
*                                     ET_HTML
*                                     CT_HEADER.
  ENDMETHOD.
  METHOD on_set_layout.
    PERFORM on_set_layout USING "iv_name
                                cs_layo.
  ENDMETHOD.
ENDCLASS.
