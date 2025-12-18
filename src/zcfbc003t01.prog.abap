*&---------------------------------------------------------------------*
*& Include          ZCFBC003T01
*&---------------------------------------------------------------------*
*--------------------------------------------------------------------*
* TABLES & Structure
*--------------------------------------------------------------------*
TABLES: sscrfields, tcurr, zcfbt0030.


*--------------------------------------------------------------------*
* CONSTANTS
*--------------------------------------------------------------------*


*--------------------------------------------------------------------*
* Local Class Define
*--------------------------------------------------------------------*
CLASS : lcl_ca_grid_tool DEFINITION DEFERRED.

*--------------------------------------------------------------------*
* Class Object
*--------------------------------------------------------------------*
DATA: grf_grid TYPE REF TO lcl_ca_grid_tool,
      grf_util TYPE REF TO zcl_ca_util.

*--------------------------------------------------------------------*
* Types
*--------------------------------------------------------------------*
TYPES: BEGIN OF ts_item,
         kurst             TYPE tcurr-kurst,
         fcode             TYPE zcfbt0030-fcode,
         ddtext            TYPE domname,
         gdatu             TYPE tcurr-gdatu,
         instalment        TYPE zcfbt0030-instalment,
         fcurr             TYPE tcurr-fcurr,
         ltext             TYPE tcurt-ltext,
         tcurr             TYPE tcurr-tcurr,
         bulletintime      TYPE tims,
         cashbuy           TYPE zcfbt0030-cashbuy,
         cashsell          TYPE zcfbt0030-cashsell,
         transfersend      TYPE zcfbt0030-transfersend,
         transferreceive   TYPE zcfbt0030-transferreceive,
         tradbasicrate     TYPE zcfbt0030-tradbasicrate,
         exchangecomrate   TYPE zcfbt0030-exchangecomrate,
         foreignchequerate TYPE zcfbt0030-foreignchequerate,
       END OF ts_item.

TYPES: BEGIN OF ts_disp.
         INCLUDE TYPE ts_item.
         INCLUDE type zcl_ca_grid_tool=>ts_ca_str.
TYPES:
       END OF ts_disp,
       tt_disp TYPE TABLE OF ts_disp.





*--------------------------------------------------------------------*
* Global Data
*--------------------------------------------------------------------*
DATA: gt_disp TYPE tt_disp.

DATA: gt_fcode  TYPE TABLE OF sy-ucomm,
      gv_okcode TYPE sy-ucomm.


*--------------------------------------------------------------------*
* Macros
*--------------------------------------------------------------------*
