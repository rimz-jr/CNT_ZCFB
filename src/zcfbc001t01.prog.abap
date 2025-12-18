*&---------------------------------------------------------------------*
*& Include          ZCFBC001T01
*&---------------------------------------------------------------------*
*--------------------------------------------------------------------*
* TABLES & Structure
*--------------------------------------------------------------------*
TABLES: sscrfields, t012k.


*--------------------------------------------------------------------*
* CONSTANTS
*--------------------------------------------------------------------*
CONSTANTS: GC_CONT  TYPE SLIS_TEXT40 VALUE 'DOCK_CONT'.

*--------------------------------------------------------------------*
* Local Class Define
*--------------------------------------------------------------------*
CLASS : lcl_ca_grid_tool DEFINITION DEFERRED.

CLASS LCL_EVENT_HANDLER DEFINITION DEFERRED.
DATA GR_EVENT TYPE REF TO LCL_EVENT_HANDLER.


*--------------------------------------------------------------------*
* Types
*--------------------------------------------------------------------*
TYPES: BEGIN OF ts_item,
         bukrs          TYPE zcfbt0010-bukrs,
         banks          TYPE zcfbt0010-banks,
         bankl          TYPE zcfbt0010-bankl,
         hbkid          TYPE zcfbt0010-hbkid,
         hktid          TYPE zcfbt0010-hktid,
         banka          TYPE bnka-banka,
         zfb_bankn      TYPE zcfbt0010-zfb_bankn,
         text1          TYPE zcfbt0010-text1,
         waers          TYPE zcfbt0010-waers,
         hkont          TYPE zcfbt0010-hkont,
         txt50          TYPE skat-txt50,
         zhkont_in      TYPE zcfbt0010-zhkont_in,
         txt20_in       TYPE skat-txt20,
         zhkont_out     TYPE zcfbt0010-zhkont_out,
         txt20_out      TYPE skat-txt20,
         zremark        TYPE zcfbt0010-zremark,
         zfb_post_type  TYPE zcfbt0010-zfb_post_type,
         zfb_post_text  TYPE ddtext,
         zfb_set_outdt  TYPE zcfbt0010-zfb_set_outdt,
         zfb_outdt_text TYPE ddtext,
         zfb_set_indt   TYPE zcfbt0010-zfb_set_indt,
         zfb_indt_text  TYPE ddtext,
         gsber          TYPE zcfbt0010-gsber,
         gtext          TYPE tgsbt-gtext,
         valid_from     TYPE zcfbt0010-valid_from,
         valid_to       TYPE zcfbt0010-valid_to,
         erdat          TYPE zcfbt0010-erdat,
         ernam          TYPE zcfbt0010-ernam,
         aedat          TYPE zcfbt0010-aedat,
         aenam          TYPE zcfbt0010-aenam,
       END OF ts_item.

TYPES: BEGIN OF ts_disp.
         INCLUDE TYPE ts_item.
*         include structure zcl_ca_grid_tool=>ts_ca_str.
TYPES:
       END OF ts_disp,
       tt_disp TYPE TABLE OF ts_disp.

TYPES: BEGIN OF ts_data.
         include structure zcfbt0010.
TYPES:   "butxt     TYPE butxt,
         bukrs_txt TYPE butxt,
         banka     TYPE bnka-banka,
         txt50     TYPE skat-txt50,
         txt20_in  TYPE skat-txt20,
         txt20_out TYPE skat-txt20,
         gtext     TYPE tgsbt-gtext.
TYPES: END OF ts_data.

*--------------------------------------------------------------------*
* Class Object
*--------------------------------------------------------------------*
DATA: grf_grid TYPE REF TO lcl_ca_grid_tool,
      grf_util TYPE REF TO zcl_ca_util.
*      grf_co   TYPE REF TO zcl_co_common.
DATA: grf_doma TYPE REF TO cl_reca_ddic_doma.

*--------------------------------------------------------------------*
* Global Data
*--------------------------------------------------------------------*
DATA: gt_disp TYPE tt_disp.
DATA: gs_data TYPE ts_data.
DATA: gs_save TYPE zcfbt0010.
DATA: gs_t001 TYPE t001.

DATA: gt_fcode  TYPE TABLE OF sy-ucomm,
      gv_okcode TYPE sy-ucomm.

DATA: gv_exit.
DATA: gv_edit.
DATA: gv_mode   TYPE char01.  "'N':New code, 'C' Change Code, 'D' Delete
DATA: gv_err.

*--------------------------------------------------------------------*
* alv  Data
*--------------------------------------------------------------------*
DATA: GR_CONT          TYPE REF TO CL_GUI_DOCKING_CONTAINER,
      GR_TOP_PAGE_CONT TYPE REF TO CL_GUI_CONTAINER,
      GR_TOPC          TYPE REF TO CL_GUI_CONTAINER,
      GR_BOTC          TYPE REF TO CL_GUI_CONTAINER,
      GR_TOP_PAGE_GRID TYPE REF TO CL_GUI_ALV_GRID,
*      GR_TOPG          TYPE REF TO CL_GUI_ALV_GRID,
      GR_GRID          TYPE REF TO CL_GUI_ALV_GRID,
      GR_DOC           TYPE REF TO CL_DD_DOCUMENT,   " TOP OF PAGE
      GR_SPLITTER      TYPE REF TO CL_GUI_SPLITTER_CONTAINER,
      GT_EXCLUDE       TYPE UI_FUNCTIONS,
      GS_VARIANT       TYPE DISVARIANT,
      GS_LAYO          TYPE LVC_S_LAYO,
      GT_SORT          TYPE LVC_T_SORT,
      GT_FCAT          TYPE LVC_T_FCAT,

      OK_CODE          TYPE SY-UCOMM,
      OK_SAVE          TYPE SY-UCOMM,
      GV_SAVE          TYPE CHAR1,
      GT_CELL          TYPE LVC_T_SCOL,
      GS_CELL          LIKE LINE OF GT_CELL.

DATA: GT_INDEX_ROWS TYPE LVC_T_ROW,
      GT_ROW_NO     TYPE LVC_T_ROID.
DATA: GS_INDEX_ROWS TYPE LVC_S_ROW,
      GS_ROW_NO     TYPE LVC_S_ROID.

DATA : GV_LINE TYPE I.
*--------------------------------------------------------------------*
* Macros
*--------------------------------------------------------------------*
