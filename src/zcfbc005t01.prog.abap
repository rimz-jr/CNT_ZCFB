*&---------------------------------------------------------------------*
*& Include          ZFBC2010T01
*&---------------------------------------------------------------------*
*--------------------------------------------------------------------*
* TABLES & Structure
*--------------------------------------------------------------------*
TABLES: sscrfields, bsik, zcfbt2010.


*--------------------------------------------------------------------*
* CONSTANTS
*--------------------------------------------------------------------*


*--------------------------------------------------------------------*
* Local Class Define
*--------------------------------------------------------------------*
CLASS : lcl_ca_grid_tool DEFINITION DEFERRED.


*--------------------------------------------------------------------*
* Types
*--------------------------------------------------------------------*
TYPES: BEGIN OF ts_item,
         zfb_pay_stat  TYPE zcfbt2010-zfb_pay_stat,
         tran_date     TYPE zcfbt2010-tran_date,
         tran_cnt      TYPE zcfbt2010-tran_cnt,
         tran_seq      TYPE zcfbt2010-tran_seq,
         zfb_pay_zuonr TYPE zcfbt2010-zfb_pay_zuonr,
         cm_cnt(10),
         belnr         TYPE zcfbt1110-belnr,
         gjahr         TYPE zcfbt1110-gjahr,   "20250520 추가 zcfbt2011필요에 의해
         buzei         TYPE zcfbt1110-buzei,   "20250520 추가 zcfbt2011필요에 의해
         blart         TYPE zcfbt1110-blart,
         budat         TYPE zcfbt1110-budat,
         netdt         TYPE zcfbt1110-netdt,
         lifnr         TYPE zcfbt1110-lifnr,
         name1         TYPE lfa1-name1,

         bschl         TYPE bsik-bschl,
         shkzg         TYPE bsik-shkzg,
         dmbtr         TYPE bsik-dmbtr,
         wrbtr         TYPE bsik-wrbtr,
         sgtxt         TYPE bsik-sgtxt,
         hkont         TYPE bsik-hkont,
         zterm         TYPE bsik-zterm,

         zlsch         TYPE bsik-zlsch,
         zlspr         TYPE bsik-zlspr,
         bvtyp         TYPE bsik-bvtyp,
         rebzg         TYPE bsik-rebzg,
         rebzj         TYPE bsik-rebzj,
         rebzz         TYPE bsik-rebzz,

         xref3         TYPE bsik-xref3,

         waers         TYPE zcfbt1110-waers,
         outbankcd     TYPE zcfbt2010-outbankcd,
         outacctno     TYPE zcfbt2010-outacctno,
         outamt        TYPE zcfbt1110-wrbtr,       "zcfbt2010-outamt,
         inbankcd      TYPE zcfbt2010-inbankcd,
         inacctno      TYPE zcfbt2010-inacctno,
         depositor     TYPE zcfbt1110-depositor,
         send_date     TYPE zcfbt2010-send_date,
         send_time     TYPE zcfbt2010-send_time,
         vblnr         TYPE zcfbt2012-vblnr,
         augbl         TYPE zcfbt2012-augbl,
         message       TYPE zcfbt2010-message,
       END OF ts_item.

TYPES: BEGIN OF ts_disp.
         INCLUDE TYPE ts_item.
         include type zcl_ca_grid_tool=>ts_ca_str.
TYPES:
       END OF ts_disp,
       tt_disp TYPE TABLE OF ts_disp.

TYPES: tt_item TYPE TABLE OF ts_item.

TYPES: BEGIN OF ts_ap.
         include structure zcfbt1110.
TYPES:   name1         TYPE lfa1-name1,
         sgtxtc        TYPE bsik-sgtxt,

         tran_date     TYPE zcfbt2010-tran_date,
         tran_cnt      TYPE zcfbt2010-tran_cnt,
         tran_seq      TYPE zcfbt2010-tran_seq,
         zfb_pay_zuonr TYPE zcfbt2010-zfb_pay_zuonr.
TYPES: END OF ts_ap,
tt_ap TYPE TABLE OF ts_ap.

TYPES: BEGIN OF ts_cm.
         include structure zcfbt1110.
TYPES:   rebzgc        TYPE bsik-rebzg,
         rebzjc        TYPE bsik-rebzj,
         rebzzc        TYPE bsik-rebzz,

         tran_date     TYPE zcfbt2010-tran_date,
         tran_cnt      TYPE zcfbt2010-tran_cnt,
         tran_seq      TYPE zcfbt2010-tran_seq,
         zfb_pay_zuonr TYPE zcfbt2010-zfb_pay_zuonr.
TYPES: END OF ts_cm,
tt_cm TYPE TABLE OF ts_cm.

TYPES: BEGIN OF ts_em.
         include structure zcfbt1110.
TYPES:   name1         TYPE lfa1-name1,
         sgtxtc        TYPE bsik-sgtxt,

         tran_date     TYPE zcfbt2010-tran_date,
         tran_cnt      TYPE zcfbt2010-tran_cnt,
         tran_seq      TYPE zcfbt2010-tran_seq,
         zfb_pay_zuonr TYPE zcfbt2010-zfb_pay_zuonr.
TYPES: END OF ts_em,
tt_em TYPE TABLE OF ts_em.

TYPES: BEGIN OF ts_col,
         tran_date     TYPE zcfbt2010-tran_date,
         zfb_pay_zuonr TYPE zcfbt2010-zfb_pay_zuonr,
         zfb_pay_stat  TYPE zcfbt2010-zfb_pay_stat,
         waers         TYPE zcfbt1110-waers,
         outdesc       TYPE zcfbt2010-outdesc,
         inbankcd      TYPE zcfbt2010-inbankcd,
         inacctno      TYPE zcfbt2010-inacctno,
         indesc        TYPE zcfbt2010-indesc,
         depositor     TYPE zcfbt1110-depositor,
         tot_cnt       TYPE i,
         sum_wrbtr     TYPE bsik-wrbtr,
       END OF ts_col.
TYPES: tt_col TYPE TABLE OF ts_col.

" 이체내역 조회( Detail )
TYPES: BEGIN OF ts_dis.
         include structure zcfbt2011.
TYPES:   name1 TYPE lfa1-name1.
TYPES: END OF ts_dis,
tt_dis TYPE TABLE OF ts_dis.
*--------------------------------------------------------------------*
* Class Object
*--------------------------------------------------------------------*
DATA: grf_grid TYPE REF TO lcl_ca_grid_tool .
*      grf_util TYPE REF TO zcl_ca_common_util.


*--------------------------------------------------------------------*
* Global Data
*--------------------------------------------------------------------*
DATA: gt_disp TYPE tt_disp,
      gt_data TYPE tt_disp,    "선택한 라인
      gs_disp TYPE ts_disp.

DATA : gt_data_auto TYPE tt_item.  "자동전표생성
DATA : gs_data_auto TYPE ts_item.

DATA: gt_ap     TYPE tt_ap.
DATA: gt_cm     TYPE tt_cm.
DATA: gt_em     TYPE tt_em.
DATA: gt_col    TYPE tt_col.
DATA: gt_2011   TYPE tt_dis.

DATA: gs_bank  TYPE zcfbt0010.


"반제전표용
DATA gt_Zbkpf  TYPE STANDARD TABLE OF Zbbkpf.
DATA gt_Zbseg  TYPE STANDARD TABLE OF Zbbseg.
DATA gt_msg    TYPE STANDARD TABLE OF fimsg.
DATA gt_bselk  TYPE STANDARD TABLE OF Zbselk.
DATA gt_bselp  TYPE STANDARD TABLE OF Zbselp.
**DATA gt_bselp2 TYPE STANDARD TABLE OF zcfis0021.
DATA: GT_BSELP_2  TYPE STANDARD TABLE OF ZCFISBSELP.
DATA: GT_BSELP2   LIKE ZBSELP2 OCCURS 0 WITH HEADER LINE.

"출금전표용
DATA gt_Bbkpf  TYPE STANDARD TABLE OF bbkpf.
DATA gt_Bbseg  TYPE STANDARD TABLE OF bbseg.

DATA: gt_fcode  TYPE TABLE OF sy-ucomm,
      gv_okcode TYPE sy-ucomm.

DATA: gs_t001 TYPE t001.



DATA: gv_exit.
DATA: gv_trcnt(2) TYPE c.

DATA: gv_datum    TYPE sy-datum,
      gv_uzeit    TYPE sy-uzeit,
      gv_datetime(19).


DATA: gr_inv TYPE RANGE OF bsik-zlsch,
      gr_col TYPE RANGE OF bsik-zlsch.

*--------------------------------------------------------------------*
* Macros
*--------------------------------------------------------------------*
