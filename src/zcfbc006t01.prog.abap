*&---------------------------------------------------------------------*
*& Include          ZFBC2010T01
*&---------------------------------------------------------------------*
*--------------------------------------------------------------------*
* TABLES & Structure
*--------------------------------------------------------------------*
TABLES: sscrfields, bsik, zcfbt2020.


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
         zfb_pay_stat    TYPE zcfbt2020-zfb_pay_stat,
         tran_date       TYPE zcfbt2020-tran_date,
         tran_cnt        TYPE zcfbt2020-tran_cnt,
         tran_seq        TYPE zcfbt2020-tran_seq,
         bukrs           TYPE zcfbt2020-bukrs,
         gjahr           TYPE zcfbt2020-gjahr,
         zfb_pay_zuonr   TYPE zcfbt2020-zfb_pay_zuonr,
         sendflag        TYPE zcfbt2020-sendflag,
         outbankcd       TYPE zcfbt2020-outbankcd,
         outacctno       TYPE zcfbt2020-outacctno,

         outamt          TYPE zcfbt1110-wrbtr,           "송금금액(내부처리)
         waers           TYPE zcfbt1110-waers,           "송금통화(내부처리)

         arrmoney        TYPE zcfbt1110-wrbtr,           "송금금액(외화)
         arrcurrency     TYPE zcfbt1110-waers,           "송금통화

         feegubun        TYPE zcfbt2020-feegubun,        "수수료부담자
         fgn_exp_acnt    TYPE zcfbt2020-fgn_exp_acnt,    "해외은행 수수료 인출계좌지정
         exp_issamt_acnt TYPE zcfbt2020-exp_issamt_acnt, "수수료 인출계좌번호
         arrsender       TYPE zcfbt2020-arrsender,       "송금인명(영문)
         arrreceiver     TYPE zcfbt2020-arrreceiver,     "수취인명(영문)
         receiveraccount TYPE zcfbt2020-receiveraccount, "수취인 계좌번호
         rev_biccode     TYPE zcfbt2020-rev_biccode,     "수취은행 코드
         receiveraddr1   TYPE zcfbt2020-receiveraddr1,   "수취인 주소1
         receiveraddr2   TYPE zcfbt2020-receiveraddr2,   "수취인 주소2
         receiveraddr3   TYPE zcfbt2020-receiveraddr3,   "수취인 주소3
         oth_nat_code    TYPE zcfbt2020-oth_nat_code,    "상대국 코드
         sup_cau_code    TYPE zcfbt2020-sup_cau_code,    "지급사유코드
         sup_cau         TYPE zcfbt2020-sup_cau,         "지급사유명

         spass_bank11    TYPE zcfbt2020-spass_bank11,    "송금경유은행1
         spass_bank21    TYPE zcfbt2020-spass_bank21,    "송금경유은행2
         spass_bank31    TYPE zcfbt2020-spass_bank31,    "송금경유은행3
         addinform1      TYPE zcfbt2020-addinform1,

         cm_cnt(10),
         belnr           TYPE zcfbt1110-belnr,
         buzei           TYPE zcfbt1110-buzei,
         blart           TYPE zcfbt1110-blart,
         budat           TYPE zcfbt1110-budat,
         netdt           TYPE zcfbt1110-netdt,
         lifnr           TYPE zcfbt1110-lifnr,
         name1           TYPE lfa1-name1,
         bschl           TYPE bsik-bschl,
         shkzg           TYPE bsik-shkzg,
         dmbtr           TYPE bsik-dmbtr,
         wrbtr           TYPE bsik-wrbtr,
         sgtxt           TYPE bsik-sgtxt,
         hkont           TYPE bsik-hkont,
         zterm           TYPE bsik-zterm,
         zlsch           TYPE bsik-zlsch,
         zlspr           TYPE bsik-zlspr,
         bvtyp           TYPE bsik-bvtyp,
         rebzg           TYPE bsik-rebzg,
         rebzj           TYPE bsik-rebzj,
         rebzz           TYPE bsik-rebzz,

         send_date       TYPE zcfbt2020-send_date,
         send_time       TYPE zcfbt2020-send_time,
         vblnr           TYPE zcfbt2022-vblnr,
         augbl           TYPE zcfbt2022-augbl,
         message         TYPE zcfbt2020-message,
       END OF ts_item.
TYPES: tt_item TYPE TABLE OF ts_item.


" ALV
TYPES: BEGIN OF ts_disp.
         INCLUDE TYPE ts_item.
         include TYPE zcl_ca_grid_tool=>ts_ca_str. "인식X
TYPES:
       END OF ts_disp,
       tt_disp TYPE TABLE OF ts_disp.


" 지급대상 AP 개별항목
TYPES: BEGIN OF ts_ap.
         include structure zcfbt1110.
TYPES:   name1         TYPE lfa1-name1,          "공급업체명
         land1         TYPE lfa1-land1,          "국가코드
         landx         TYPE t005t-landx,         "국가명(EN)
         ort01         TYPE lfa1-ort01,          "도시
         stras         TYPE lfa1-stras,          "도로 주소 및 번지

         tran_date     TYPE zcfbt2020-tran_date,
         tran_cnt      TYPE zcfbt2020-tran_cnt,
         tran_seq      TYPE zcfbt2020-tran_seq,
         zfb_pay_zuonr TYPE zcfbt2020-zfb_pay_zuonr.
TYPES: END OF ts_ap,
tt_ap TYPE TABLE OF ts_ap.

" Credit Memo 개별항목
TYPES: BEGIN OF ts_cm.
         include structure zcfbt1110.
TYPES:   rebzgc        TYPE bsik-rebzg,
         rebzjc        TYPE bsik-rebzj,
         rebzzc        TYPE bsik-rebzz,

         tran_date     TYPE zcfbt2020-tran_date,
         tran_cnt      TYPE zcfbt2020-tran_cnt,
         tran_seq      TYPE zcfbt2020-tran_seq,
         zfb_pay_zuonr TYPE zcfbt2020-zfb_pay_zuonr.
TYPES: END OF ts_cm,
tt_cm TYPE TABLE OF ts_cm.


" 해외송금 이체내역 Detail
TYPES: BEGIN OF ts_dis.
         include structure zcfbt2021.
TYPES:   name1 TYPE lfa1-name1.
TYPES: END OF ts_dis,
tt_dis TYPE TABLE OF ts_dis.

TYPES tt_code_master TYPE TABLE OF ZCCACS_0010   . " zcaddl_code_master . "존재X
*--------------------------------------------------------------------*
* Class Object
*--------------------------------------------------------------------*
DATA: grf_grid TYPE REF TO lcl_ca_grid_tool .
*      grf_util TYPE REF TO zcl_ca_common_util. "존재X


*--------------------------------------------------------------------*
* Global Data
*--------------------------------------------------------------------*
DATA: gt_disp TYPE tt_disp,
      gt_data TYPE tt_disp,    "선택한 라인
      gs_disp TYPE ts_disp.

DATA: gt_ap   TYPE tt_ap,
      gt_cm   TYPE tt_cm,
      gt_2021 TYPE tt_dis.

DATA: gt_bank     TYPE TABLE OF zcfbt0010,
      gs_bank     TYPE          zcfbt0010,
      gs_fee_acct TYPE          zcfbt0010,
      gs_t001     TYPE          t001.

DATA: gt_bbkpf  TYPE STANDARD TABLE OF Zbbkpf,
      gt_bbseg  TYPE STANDARD TABLE OF Zbbseg,
      gt_msg    TYPE STANDARD TABLE OF fimsg,
      gt_bselk  TYPE STANDARD TABLE OF Zbselk,
      gt_bselp  TYPE STANDARD TABLE OF Zbselp.
**      gt_bselp2 TYPE STANDARD TABLE OF zcfis0021.
DATA: GT_BSELP_2  TYPE STANDARD TABLE OF ZCFISBSELP.
DATA: GT_BSELP2   LIKE ZBSELP2 OCCURS 0 WITH HEADER LINE.


DATA: gt_fcode  TYPE TABLE OF sy-ucomm,
      gv_okcode TYPE sy-ucomm,
      gv_exit.

DATA: gv_trcnt(2)      TYPE c.
DATA: gv_arrsender(35) TYPE c.  "송금인명

DATA gt_master  TYPE tt_code_master.

*--------------------------------------------------------------------*
* Macros
*--------------------------------------------------------------------*
