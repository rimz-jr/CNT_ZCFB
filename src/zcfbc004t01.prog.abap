*&---------------------------------------------------------------------*
*& Include          ZFBC1110T01
*&---------------------------------------------------------------------*
*--------------------------------------------------------------------*
* TABLES & Structure
*--------------------------------------------------------------------*
TABLES: sscrfields, bseg, bsik.


*--------------------------------------------------------------------*
* CONSTANTS
*--------------------------------------------------------------------*
CONSTANTS: gc_ap TYPE char02 VALUE 'AP',   "지급대상
           gc_cm TYPE char02 VALUE 'CM',   "Credit Memo
           gc_ex TYPE char02 VALUE 'EX',   "예외대상
           gc_dr TYPE char02 VALUE 'DR'.   "차변미결(임직원)


*--------------------------------------------------------------------*
* Local Class Define
*--------------------------------------------------------------------*
CLASS : lcl_ca_grid_tool DEFINITION DEFERRED.


*--------------------------------------------------------------------*
* Types
*--------------------------------------------------------------------*
TYPES: BEGIN OF ts_item,
         bukrs         TYPE  bsik-bukrs,  "회사코드
         lifnr         TYPE  bsik-lifnr,  "구매처
         name1         TYPE  lfa1-name1,  "구매처명
         netdt         TYPE  bseg-netdt,  "지급만기일
         kidno         TYPE  bsik-kidno,  "지급 참조
         augbl         TYPE  bsak-augbl,  "반제전표
         augdt         TYPE  bsak-augdt,  "반제일자
         waers         TYPE  bsik-waers,  "통화키
         wrbtr         TYPE  bsik-wrbtr,  "거래금액
         dmbtr         TYPE  bsik-dmbtr,  "현지통화금액
         zlspr         TYPE  bsik-zlspr,  "지급보류
         zlsch         TYPE  bsik-zlsch,  "지급방법
         zterm         TYPE  bsik-zterm,  "지급조건
         text1         TYPE  t052u-text1, "지급조건명
         blart         TYPE  bsik-blart,  "전표유형
         budat         TYPE  bsik-budat,  "전기일
         zfbdt         TYPE  bsik-zfbdt,  "만기일 계산을 위한 기준일
         gjahr         TYPE  bsik-gjahr,  "회계연도
         belnr         TYPE  bsik-belnr,  "전표번호
         buzei         TYPE  bsik-buzei,  "개별항목
         rebzg         TYPE  bsik-rebzg,  "송장참조번호
         rebzj         TYPE  bsik-rebzj,  "송장참조 회계연도
         rebzz         TYPE  bsik-rebzz,  "송장참조 개별항목
         hkont         TYPE  bsik-hkont,  "계정
         txt20         TYPE  skat-txt20,  "계정명
         sgtxt         TYPE  bsik-sgtxt,  "적요
         bvtyp         TYPE  bsik-bvtyp,  "파트너 은행
         xref3         TYPE  bsik-xref3,
         banks         LIKE  lfbk-banks,   "은행 국가 키
         bankl         LIKE  lfbk-bankl,   "입금은행
         banka         LIKE  bnka-banka,   "입금은행명
         bankn         LIKE  lfbk-bankn,   "은행 계정 번호
         bkref         LIKE  lfbk-bkref,   "은행 계좌 정보에 관한 참조 사양

         zfb_bankn     LIKE  zcfbt0010-zfb_bankn,  "입금계좌
         koinh         LIKE  lfbk-koinh,    "예금주
         depositor     LIKE  zcfbt2010-inownernm,  "예금주명 조회

         zuonr         TYPE  bsik-zuonr, "지정
         bschl         TYPE  bsik-bschl, "전기키
         shkzg         TYPE  bsik-shkzg, "차/대변지시자
         awtyp         TYPE  bsik-awtyp, "참조절차

         ap_gubun      TYPE  char02,                  "AP, Credit Memo 구분
         zfb_pay_zuonr LIKE  zcfbt2010-zfb_pay_zuonr,  "펌뱅킹 지급 Key
         zfb_pay_stat  LIKE  zcfbt2010-zfb_pay_stat,   "펌뱅킹 출금 전송 상태(원화)
         zfb_pay_stat2 LIKE  zcfbt2010-zfb_pay_stat,   "펌뱅킹 출금 전송 상태(외화)
         msg(200),
       END OF ts_item.

TYPES: BEGIN OF ts_disp.
         INCLUDE TYPE ts_item.
         include type zcl_ca_grid_tool=>ts_ca_str. "인식X
TYPES:
       END OF ts_disp,
       tt_disp TYPE TABLE OF ts_disp.

TYPES: BEGIN OF ts_coll,
         zfb_pay_zuonr TYPE zcfbt2010-zfb_pay_zuonr,
         waers         TYPE bsik-waers,
         wrbtr         TYPE bsik-wrbtr,
         dmbtr         TYPE bsik-dmbtr,
         tot_cnt       TYPE i,
       END OF ts_coll.
TYPES: tt_coll TYPE TABLE OF ts_coll.

TYPES: BEGIN OF ts_docu,
         lifnr TYPE bsik-lifnr,
         gjahr TYPE bsik-gjahr, "회계연도
         belnr TYPE bsik-belnr, "전표번호
         buzei TYPE bsik-buzei, "개별항목
       END OF ts_docu.
TYPES: tt_docu TYPE TABLE OF ts_docu.


TYPES: BEGIN OF ts_bvtyp,
         bvtyp     TYPE bvtyp,
         banks     TYPE banks,
         bankl     TYPE bankl,
         zfb_bankn TYPE zcefb_acct_no,
         koinh     TYPE koinh_fi,
       END OF ts_bvtyp.
TYPES: tt_bvtyp TYPE TABLE OF ts_bvtyp.


TYPES: BEGIN OF ts_index,
         rowtype       TYPE lvc_rtype,
         index         TYPE lvc_index,
         ap_gubun      TYPE char02,
         zfb_pay_zuonr TYPE zcefb_pay_zuonr,
       END OF ts_index.
TYPES: tt_index TYPE TABLE OF ts_index.

* 펌뱅킹 원화 전송내역
TYPES: BEGIN OF ts_fbbc,
         zfb_pay_stat TYPE zcfbt2010-zfb_pay_stat.
         include structure zcfbt2011.
TYPES: END OF ts_fbbc,
tt_fbbc TYPE TABLE OF ts_fbbc.

* 펌뱅킹 외화 전송내역
TYPES: BEGIN OF ts_fbfc,
         zfb_pay_stat TYPE zcfbt2010-zfb_pay_stat.
         include structure zcfbt2021.
TYPES: END OF ts_fbfc,
tt_fbfc TYPE TABLE OF ts_fbfc.

TYPES: BEGIN OF ts_plan,
         seq,
         zuonr     TYPE  bsik-zuonr,
         lifnr     TYPE  bsik-lifnr,  "구매처
         name1     TYPE  lfa1-name1,  "구매처명
         txt20     TYPE  skat-txt20,  "계정명
         banka     LIKE  bnka-banka,   "은행명
*         banks     LIKE  lfbk-banks,   "은행 국가 키
         bankl     LIKE  lfbk-bankl,   "은행코드
         bankn     LIKE  lfbk-bankn,   "은행 계정 번호
         zfb_bankn LIKE  zcfbt0010-zfb_bankn,  "입금계좌
         waers     TYPE  bsik-waers,  "통화키
*         dmbtr     TYPE  bsik-dmbtr,  "현지통화금액
*         wrbtr     TYPE  bsik-wrbtr,  "거래금액
         dmbtr(18),    "현지통화금액
         wrbtr(18),   "거래금액
         sgtxt     TYPE  bsik-sgtxt,  "적요
       END OF ts_plan,
       tt_plan TYPE TABLE OF ts_plan.

TYPES: BEGIN OF ts_sum,
         zlsch TYPE  bsik-zlsch,
         waers TYPE  bsik-waers,  "통화키
         dmbtr TYPE  bsik-dmbtr,  "현지통화금액
       END OF ts_sum,
       tt_sum TYPE TABLE OF ts_sum.

TYPES: BEGIN OF ts_xlsx,
         seq,
         lifnr     TYPE  bsik-lifnr,  "구매처
         name1     TYPE  lfa1-name1,  "구매처명
         txt20     TYPE  skat-txt20,  "계정명
         banka     LIKE  bnka-banka,   "은행명
         bankl     LIKE  lfbk-bankl,   "은행코드
         bankn     LIKE  lfbk-bankn,   "은행 계정 번호
         zfb_bankn LIKE  zcfbt0010-zfb_bankn,  "입금계좌
         waers     TYPE  bsik-waers,  "통화키
         dmbtr(18),    "현지통화금액
         wrbtr(18),   "거래금액
         sgtxt     TYPE  bsik-sgtxt,  "적요
       END OF ts_xlsx,
       tt_xlsx TYPE TABLE OF ts_xlsx.

TYPES: BEGIN OF ts_xlsxs,
         seq,
         name1     TYPE  lfa1-name1,  "구매처명
         txt20     TYPE  skat-txt20,  "계정명
         waers     TYPE  bsik-waers,  "통화키
         dmbtr(18),    "현지통화금액
         wrbtr(18),   "거래금액
       END OF ts_xlsxs,
       tt_xlsxs TYPE TABLE OF ts_xlsxs.

*--------------------------------------------------------------------*
* Class Object
*--------------------------------------------------------------------*
DATA: grf_grid TYPE REF TO lcl_ca_grid_tool .
*      grf_util TYPE REF TO zcl_ca_common_util. "존재X


*--------------------------------------------------------------------*
* Global Data
*--------------------------------------------------------------------*
DATA: gt_disp TYPE tt_disp,
      gs_disp TYPE ts_disp.

DATA: gt_temp TYPE tt_disp,
      gs_temp TYPE ts_disp.

DATA : gt_bdcdata LIKE TABLE OF bdcdata WITH HEADER LINE,
       gt_msgtab  LIKE TABLE OF bdcmsgcoll WITH HEADER LINE.
DATA : gs_params LIKE ctu_params.

DATA: BEGIN OF gs_chc,
*         lifnr TYPE bsik-lifnr,   "거래처
        zterm TYPE bsik-zterm,   "지급조건
        text1 TYPE t052u-text1,  "지급조건명
        zfbdt TYPE bsik-zfbdt,   "지급만기일
        bvtyp TYPE bsik-bvtyp,   "파트너 은행
        xref3 TYPE bsik-xref3.   "참조키3(가상계좌)
DATA:END OF gs_chc.

DATA: gt_1110 TYPE TABLE OF zcfbt1110,
      gs_1110 TYPE zcfbt1110.

DATA: gt_fbbc TYPE tt_fbbc,
      gs_fbbc TYPE ts_fbbc.
DATA: gt_fbfc TYPE tt_fbfc,
      gs_fbfc TYPE ts_fbfc.

DATA: gt_ucomm TYPE tt_disp,
      gs_ucomm TYPE ts_disp.
DATA: gt_apidx TYPE tt_index,
      gs_apidx TYPE ts_index.
DATA: gt_cmidx TYPE tt_index,
      gs_cmidx TYPE ts_index.
DATA: gt_clidx TYPE tt_index,
      gs_clidx TYPE ts_index.
DATA: gt_dridx TYPE tt_index,
      gs_dridx TYPE ts_index.
DATA: gt_exidx TYPE tt_index,
      gs_exidx TYPE ts_index.
DATA: gt_bvtyp TYPE tt_bvtyp,
      gs_bvtyp TYPE ts_bvtyp.


DATA: gv_dtype(10).
DATA: gt_fcode  TYPE TABLE OF sy-ucomm,
      gv_okcode TYPE sy-ucomm.
DATA: gv_datum TYPE datum.    "지급확정->집행일자
DATA: gs_t001 TYPE t001.
DATA: gv_lifnr TYPE lifnr.   "일괄변경 거래처
DATA: gv_exit.
DATA: gv_chk.
DATA: gv_suc_cnt TYPE i,
      gv_err_cnt TYPE i.
DATA: gv_channel TYPE char10,
      gv_bizno   TYPE char13.

DATA: gr_zfbstat TYPE RANGE OF zcefb_pay_stat.

*--------------------------------------------------------------------*
* Macros
*--------------------------------------------------------------------*
