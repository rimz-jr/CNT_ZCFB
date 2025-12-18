*&---------------------------------------------------------------------*
*& Include          ZCFBC002T01
*&---------------------------------------------------------------------*

*--------------------------------------------------------------------*
* TABLES & Structure
*--------------------------------------------------------------------*
tables: sscrfields,
        bkpf,
        zcfbt1020.


*--------------------------------------------------------------------*
* Local Class Define
*--------------------------------------------------------------------*
CLASS : lcl_ca_grid_tool DEFINITION DEFERRED.


*--------------------------------------------------------------------*
* Class Object
*--------------------------------------------------------------------*
DATA: grf_grid TYPE REF TO lcl_ca_grid_tool ,
      grf_util TYPE REF TO ZCL_CA_UTIL.


*--------------------------------------------------------------------*
* Types
*--------------------------------------------------------------------*
TYPES: BEGIN OF ts_item,
         gubun      TYPE char10,                "구분
         bukrs      TYPE zcfbt1020-bukrs,        "회사코드
         if_trc_id  TYPE zcfbt1020-if_trc_id,    "I/F Tracking ID
         if_item_no TYPE zcfbt1020-if_item_no,   "인터페이스 아이템번호
         bankcd     TYPE zcfbt1020-bankcd,       "은행키
         banka      TYPE bnka-banka,            "은행명
         acct_no    TYPE zcfbt1020-acct_no,      "계좌번호
         zremark    TYPE zcfbt0010-zremark,      "계좌용도
         currcd     TYPE zcfbt1020-currcd,       "통화키
         tran_date  TYPE dats,                  "거래일자
         tran_time  TYPE tims,                  "거래시간
         in_bal     TYPE bseg-wrbtr,            "입금액
         out_bal    TYPE bseg-wrbtr,            "출금액
         tran_bal   TYPE bseg-wrbtr,            "잔액
         jukyo      TYPE zcfbt1020-jukyo,        "적요
         tran_des   TYPE zcfbt1020-tran_des,     "이체매체
         tran_dep   TYPE zcfbt1020-tran_dep,     "취급점
         tran_gb    TYPE zcfbt1020-tran_gb,      "입출금구분
         tran_gb_nm TYPE zcfbt1020-tran_gb_nm,   "입출금구분명
         zfb_bstat  TYPE zcfbt1020-zfb_bstat,    "전표처리 구분
         dbtabname  TYPE zcfbt1020-dbtabname,    "원본 테이블
         belnr      TYPE zcfbt1020-belnr,        "전표번호
         gjahr      TYPE zcfbt1020-gjahr,        "회계연도
         augbl      TYPE bsas_view-augbl,       "반제전표
         augdt      TYPE bsas_view-augdt,       "반제일
         message    TYPE zcfbt1020-message,      "메세지
       END OF ts_item.
TYPES: tt_item TYPE TABLE OF ts_item.

" ALV
TYPES: BEGIN OF ts_disp.
         INCLUDE TYPE ts_item.
         INCLUDE type zcl_ca_grid_tool=>ts_ca_str.
TYPES:
       END OF ts_disp,
       tt_disp TYPE TABLE OF ts_disp.

*--------------------------------------------------------------------*
* Global Data
*--------------------------------------------------------------------*
DATA: gs_t001     TYPE          t001.

DATA: gt_fcode  TYPE TABLE OF sy-ucomm,
      gv_okcode TYPE sy-ucomm,
      gv_exit.

DATA: gt_disp TYPE tt_disp,
      gs_disp TYPE ts_disp.

DATA: gt_data TYPE tt_disp.

DATA: gt_bank TYPE TABLE OF zcfbt0010,
      gs_bank TYPE zcfbt0010.

DATA: gt_t003   TYPE TABLE OF t003.

DATA: gt_bbkpf  TYPE STANDARD TABLE OF bbkpf,
      gt_bbseg  TYPE STANDARD TABLE OF bbseg,
      gt_msg    TYPE STANDARD TABLE OF fimsg,
      gt_bselk  TYPE STANDARD TABLE OF bselk,
      gt_bselp  TYPE STANDARD TABLE OF bselp,
      gt_bselp2 TYPE STANDARD TABLE OF zCfis0021.

DATA: gr_chk      TYPE RANGE OF zCfbt1020-tran_gb.


CONSTANTS: gc_tab_bt(8) VALUE 'ZCFBT1021',  "[FB] 집금처리 결과 수신 내역
           gc_tab_bc(8) VALUE 'ZCFBT2012',  "[FB] 원화지급이체 FirmBanking Document
           gc_tab_fc(8) VALUE 'ZCFBT2022'.  "[FB] 해외송금 FirmBanking Document
