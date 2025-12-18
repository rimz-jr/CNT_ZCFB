*&---------------------------------------------------------------------*
*& Include          ZFBC2010F01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form initialization
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM initialization .

*.
  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_t )  TO so_zlsch.

  ZCL_CA_UTIL=>get_ca_code_value( EXPORTING iv_cd_class = 'FB0004'
                                         IMPORTING et_master   = gt_master ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form modify_screen
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM modify_screen .

  LOOP AT SCREEN.
    IF rb_tra = zfb01_x.
      IF screen-group1 = 'EXP' OR screen-name = 'P_AUTO'.
        screen-active = 0.
        MODIFY SCREEN.
      ENDIF.
    ENDIF.
    IF screen-name = 'SO_ZLSCH-LOW' OR screen-name = 'SO_ZLSCH-HIGH'.
      screen-input = 0.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form create_obj
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM create_obj .

*  grf_util = NEW ZCL_CA_UTIL( ).
  grf_grid = NEW lcl_ca_grid_tool( ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form check_authority
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM check_authority .

  ZCL_CA_UTIL=>authority_check( EXPORTING iv_bukrs = pa_bukrs
                                       RECEIVING rv_subrc = DATA(lv_subrc) ).
  IF lv_subrc NE 0.
    LEAVE PROGRAM.
  ELSE.
    CLEAR gs_t001.
    SELECT SINGLE *
      FROM t001
      INTO gs_t001
     WHERE bukrs = pa_bukrs.

    IF sy-subrc = 0.
      "영문 법인명 -> 송금인명(영문)  지정
      SELECT SINGLE name1 INTO gv_arrsender
        FROM adrc
       WHERE addrnumber = gs_t001-adrnr
         AND nation     = zfb01_h
         AND date_to    = '99991231'.
    ENDIF.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form check_lines
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LV_CHK
*&---------------------------------------------------------------------*
FORM check_lines  USING pt_rows TYPE lvc_t_row
                        pv_chk.

  DATA ls_disp LIKE gs_disp.

  grf_grid->get_grid( )->get_selected_rows( IMPORTING et_index_rows = pt_rows ).

  TRY.
      ls_disp = CORRESPONDING #( gt_disp[ pt_rows[ 1 ]-index ] ).
    CATCH cx_root.
      MESSAGE s013 DISPLAY LIKE zfb01_warning.  "선택된 항목이 없습니다
      pv_chk = abap_true.
  ENDTRY.

  CLEAR : gt_data, gt_data[].
  DELETE pt_rows WHERE rowtype IS NOT INITIAL.
  gt_data = VALUE #( FOR ls_row IN pt_rows ( VALUE #( gt_disp[ ls_row-index ] OPTIONAL ) ) ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form append_table
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM append_table USING  pt_rows TYPE lvc_t_row.

*.
  DATA: lt_ap TYPE tt_ap,
        ls_ap TYPE ts_ap.
  DATA: lt_cm TYPE tt_cm,
        ls_cm TYPE ts_cm.
  DATA: ls_data TYPE ts_disp.


*-- 1) zCfbt2020  [FB] 해외송금 FirmBanking Header : Insert
  TRY.
      INSERT zCfbt2020 FROM TABLE @( VALUE #( FOR _s_data IN gt_data
                                            ( VALUE #( BASE CORRESPONDING #( _s_data )
                                                       bukrs = pa_bukrs
                                                       gjahr = _s_data-tran_date+0(4)
                                                       zfb_pay_stat = 'X'
*                                                       arrmoney = _s_data-outamt    "해외송금
                                                       remarks = _s_data-zlsch && _s_data-belnr && _s_data-buzei
                                                       memo = _s_data-tran_cnt && _s_data-tran_seq && '_' && _s_data-sgtxt
                                                       tran_key = 'PAYMENT_FC_' &&
                                                                  _s_data-tran_date && _s_data-tran_cnt && _s_data-tran_seq
                                                       erdat = sy-datum
                                                       erzet = sy-uzeit
                                                       ernam = sy-uname ) ) ) ).
    CATCH cx_root.
      ROLLBACK WORK.
      MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m01. "이체 내역 전송에 실패했습니다.
      EXIT.
  ENDTRY.


*-- 2) zCfbt2021  [FB] 해외송금 FirmBanking Detail  : Insert
*     2.1> GT_AP  : 개별지급대상의 AP 항목
  TRY.
      "선택된 이체대상의 지급대상 AP 항목
      CLEAR: ls_data, ls_ap, lt_ap.
      LOOP AT gt_data INTO ls_data.
        LOOP AT gt_ap INTO ls_ap WHERE zuonr = ls_data-zfb_pay_zuonr.
          ls_ap-tran_date     = ls_data-tran_date.
          ls_ap-tran_cnt      = ls_data-tran_cnt.
          ls_ap-tran_seq      = ls_data-tran_seq.
          ls_ap-zfb_pay_zuonr = ls_data-zfb_pay_zuonr.

          APPEND ls_ap TO lt_ap.
        ENDLOOP.
      ENDLOOP.

      "Insert
      INSERT zCfbt2021 FROM TABLE @( VALUE #( FOR _s_ap IN lt_ap
                                           ( VALUE #( BASE CORRESPONDING #( _s_ap )
                                                      bukrs = pa_bukrs
                                                      erdat = sy-datum
                                                      erzet = sy-uzeit
                                                      ernam = sy-uname ) ) ) ).
    CATCH cx_root.
      ROLLBACK WORK.
      MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m01. "이체 내역 전송에 실패했습니다.
      EXIT.
  ENDTRY.

*     2.2> GT_CM : 개별지급대상의 Credit Memo
  TRY.
      "선택된 이체대상의 Credit Memo 지정
      CLEAR: ls_data, ls_cm, lt_cm.
      LOOP AT gt_data INTO ls_data.
        LOOP AT gt_cm INTO ls_cm WHERE zuonr = ls_data-zfb_pay_zuonr.
          ls_cm-tran_date     = ls_data-tran_date.
          ls_cm-tran_cnt      = ls_data-tran_cnt.
          ls_cm-tran_seq      = ls_data-tran_seq.
          ls_cm-zfb_pay_zuonr = ls_data-zfb_pay_zuonr.

          APPEND ls_cm TO lt_cm.
        ENDLOOP.
      ENDLOOP.

      "Insert
      INSERT zCfbt2021 FROM TABLE @( VALUE #( FOR _s_cm IN lt_cm
                                            ( VALUE #( BASE CORRESPONDING #( _s_cm )
                                                       bukrs = pa_bukrs
                                                       erdat = sy-datum
                                                       erzet = sy-uzeit
                                                       ernam = sy-uname ) ) ) ).
    CATCH cx_root.
      ROLLBACK WORK.
      MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m01. "Data insert error.
      EXIT.
  ENDTRY.


*-- 3)  ZFBT2012 ZFBT2010 테이블에 저장되는 키값 기준으로 동일하게 데이터를 구성.
*( 전표이력 관리를 위한 테이블임 )
  TRY.
      INSERT zCfbt2022 FROM TABLE @( VALUE #( FOR _s_data IN gt_data
                                            ( VALUE #( BASE CORRESPONDING #( _s_data )
                                                       bukrs = pa_bukrs
                                                       gjahr = _s_data-tran_date+0(4)
                                                       erdat = sy-datum
                                                       erzet = sy-uzeit
                                                       ernam = sy-uname ) ) ) ).
    CATCH cx_root.
      ROLLBACK WORK.
      MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m01. "이체 내역 전송에 실패했습니다.
      EXIT.
  ENDTRY.


*4.	위 3개의 테이블을 INSERT 처리하고, 3개 테이블 모두 INSERT 성공인 경우에만 COMMIT 처리하고, 하나라도 실패한 경우 ROLLBACK 처리한다.
  COMMIT WORK.

*  SORT pt_rows BY index DESCENDING.
  LOOP AT pt_rows INTO DATA(ls_row).
    CLEAR ls_data.
    ls_data = gt_disp[ ls_row-index ].

    ls_data-zfb_pay_stat = 'X'.
    ls_data-status       = icon_transfer.
    MODIFY gt_disp FROM ls_data INDEX ls_row-index.
  ENDLOOP.


*5.	최종 처리 결과에 대해 메시지 처리
*성공인 경우,
*메시지 : 총 x건의 이체내역 전송이 완료되었습니다.
  DATA(lv_cnt) = lines( gt_data ).
  MESSAGE s031 WITH lv_cnt.


*.  ALV REFRESH 처리
  grf_grid->get_grid( )->refresh_table_display( ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form lock_program
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM lock_program .

*프로그램 lock 처리 좀더 세밀하게 들어가야 할듯!
  IF ZCL_CA_UTIL=>process_lock( iv_job = |{ sy-cprog }_{ COND #( WHEN pa_bukrs IS INITIAL THEN '@@' ELSE pa_bukrs ) }| ) IS INITIAL.

  ELSE.
    gv_exit = abap_on.
  ENDIF.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_document
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM make_document USING  pt_rows TYPE lvc_t_row..

  DATA: ls_disp TYPE ts_disp.

  LOOP AT pt_rows INTO DATA(ls_row).

    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

*“BKPF
    APPEND VALUE #( tcode = 'FB01'
                    bukrs = pa_bukrs
                    blart = 'T2'
                    waers = gs_t001-waers
                    bktxt = '출금' && ls_disp-zfb_pay_zuonr
                    budat = ls_disp-tran_date
                    bldat = ls_disp-tran_date )  TO gt_bbkpf.

*“LINE : 출금
    APPEND VALUE #( newbs = '50'
                    newko = gs_bank-hkont
                    wrbtr = ZCL_CA_GRID_TOOL=>conv_cur_amt_to_extr( ls_disp-outamt )
                    sgtxt = '집금' && ls_disp-zfb_pay_zuonr
                    valut = ls_disp-tran_date )  TO gt_bbseg.
*“LINE : 출금가계정
    APPEND VALUE #( newbs = '40'
                    newko = gs_bank-zhkont_out
                    wrbtr = ZCL_CA_GRID_TOOL=>conv_cur_amt_to_extr( ls_disp-outamt )
                    sgtxt = '출금' && ls_disp-zfb_pay_zuonr
                    zuonr = ls_disp-zfb_pay_zuonr )  TO gt_bbseg.

*ZFI_DOC_POSTING
    call function 'ZFI_DOC_POSTING'
      EXPORTING
        iv_post_type = 'C'
        iv_bdc_mode  = p_bdcmd
      TABLES
        it_bbkpf     = gt_bbkpf
        it_bbseg     = gt_bbseg
        et_msg       = gt_msg.

    READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
    IF sy-subrc = 0.  "전표생성
*      전표가 성공인 경우,
      ls_disp-vblnr = ls_msg-msgv1.
      PERFORM make_message USING ls_msg CHANGING ls_disp-message.
*
*      zfbt2012 테이블에서 해당하는 아래의 필드 값에 대해 update(modify) 처리 한다.
      UPDATE zCfbt2022 SET vblnr = ls_disp-vblnr
                          aedat = sy-datum
                          aezet = sy-uzeit
                          aenam = sy-uname
                    WHERE tran_date     = ls_disp-tran_date
                      AND tran_cnt      = ls_disp-tran_cnt
                      AND tran_seq      = ls_disp-tran_seq
                      AND bukrs         = pa_bukrs
                      AND gjahr         = ls_disp-tran_date+0(4)
                      AND zfb_pay_zuonr = ls_disp-zfb_pay_zuonr.

      COMMIT WORK.
    ELSE.
*      전표가 실패인 경우, 전표 처리 결과 메시지 구성
      READ TABLE gt_msg INTO ls_msg WITH KEY msgty = 'E'.
      IF sy-subrc = 0.
        PERFORM make_message USING ls_msg CHANGING ls_disp-message.
      ENDIF.

    ENDIF.

    MODIFY gt_disp FROM ls_disp INDEX ls_row-index.
    CLEAR : gt_bbkpf, gt_bbkpf[], gt_bbseg, gt_bbseg[], gt_msg, gt_msg[].

  ENDLOOP.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_message
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LS_MSG
*&      <-- GS_DATA_MESSAGE
*&---------------------------------------------------------------------*
FORM make_message  USING    ps_msg TYPE fimsg
                   CHANGING ps_message.

  CALL FUNCTION 'FORMAT_MESSAGE'
    EXPORTING
      id        = ps_msg-msgid
      no        = ps_msg-msgno
      v1        = ps_msg-msgv1
      v2        = ps_msg-msgv2
      v3        = ps_msg-msgv3
      v4        = ps_msg-msgv4
    IMPORTING
      msg       = ps_message
    EXCEPTIONS
      not_found = 1
      OTHERS    = 2.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_reverse_document
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM make_reverse_document USING  pt_rows TYPE lvc_t_row.

  DATA: ls_disp TYPE ts_disp.
*ZFI_DOC_REVERSE
  DATA lv_stblg TYPE stblg.
  DATA lv_mcode TYPE msgty.
  DATA lv_msg   TYPE bapi_msg.

  LOOP AT pt_rows INTO DATA(ls_row).
    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

    call function 'ZFI_DOC_REVERSE'
      EXPORTING
        iv_bukrs = pa_bukrs
        iv_belnr = ls_disp-vblnr  "belnr
        iv_gjahr = ls_disp-budat(4)
      IMPORTING
        ev_stblg = lv_stblg
        ev_mcode = lv_mcode
        ev_msg   = lv_msg.


    IF lv_stblg IS NOT INITIAL.  "전표생성
*     역분개 성공인 경우
      ls_disp-vblnr = space.
      ls_disp-message = TEXT-m07.  "'전표 생성에 성공하였습니다.

*      zfbt2012 테이블에서 해당하는 아래의 필드 값에 대해 update(modify) 처리 한다.
      UPDATE zCfbt2022 SET vblnr = space
                          aedat = sy-datum
                          aezet = sy-uzeit
                          aenam = sy-uname
                    WHERE tran_date     = ls_disp-tran_date
                      AND tran_cnt      = ls_disp-tran_cnt
                      AND tran_seq      = ls_disp-tran_seq
                      AND bukrs         = pa_bukrs
                      AND gjahr         = ls_disp-tran_date+0(4)
                      AND zfb_pay_zuonr = ls_disp-zfb_pay_zuonr.

      COMMIT WORK.

    ELSE.
*     역분개 실패인 경우
      ls_disp-message = lv_msg.

    ENDIF.

*    DATA ls_inx TYPE syindex.
*    PERFORM get_index USING gs_data-tran_date
*                            gs_data-tran_cnt
*                            gs_data-tran_seq
*                            gs_data-zfb_pay_zuonr
*                            gs_data-belnr
*                            gs_data-gjahr
*                            gs_data-buzei
*                   CHANGING ls_inx.

    MODIFY gt_disp FROM ls_disp INDEX ls_row-index.
*                                TRANSPORTING vblnr message.
    CLEAR : lv_stblg, lv_mcode, lv_msg.

  ENDLOOP.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_fb05_document
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM make_fb05_document USING  pt_rows TYPE lvc_t_row.

  DATA: ls_disp TYPE ts_disp.

  DATA lv_bukrs       TYPE bukrs.
  DATA lv_belnr       TYPE belnr_d.
  DATA lv_gjahr       TYPE gjahr.

  DATA: LS_MSG        TYPE FIMSG.

  LOOP AT pt_rows INTO DATA(ls_row).
    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

*A.	반제처리 시, BUKRS / ZFB_PAY_ZUONR 의 값을 기준으로 BSIS에서 출금가계정에 대한 미결내역,
* BSIK 에서 채무에 대한 미결항목을 추출하여 구성한다.

*“BKPF
    APPEND VALUE #( SERIAL = '0001'
                    tcode = 'FB05'
                    bukrs = pa_bukrs
                    blart = 'ZP'
                    waers = gs_t001-waers
                    auglv = 'UMBUCHNG'
                    bktxt = '출금반제' && ls_disp-zfb_pay_zuonr
                    budat = ls_disp-tran_date
                    bldat = ls_disp-tran_date )  TO gt_bbkpf.

***“BSELK : 출금가계정 선택
***계정유형 : S
***계정 : GS_BANK-ZHKONT_OUT.
**    APPEND VALUE #( agbuk = pa_bukrs
**                    agkon = gs_bank-zhkont_out
**                    agkoa = zfb01_s
**                    )  TO gt_bselk.
**
***“BSELP 출금가계정(1건)
***BELNR = GS_MAIN-(ZFB_PAY_)ZUONR+1(17)
***미결항목을 가져올 때는 BSIS 에서
***BUKRS /ZUONR 조건으로 해당하는 항목을 추출하여 구성함
**    DATA  : lv_belnrp TYPE belnr_d,
**            lv_gjahrp TYPE gjahr,
**            lv_buzeip TYPE buzei.
**    "VBLNR
**    SELECT SINGLE belnr gjahr buzei
**      FROM bsis
**      INTO ( lv_belnrp, lv_gjahrp, lv_buzeip )
**     WHERE bukrs = pa_bukrs
**       AND zuonr = ls_disp-zfb_pay_zuonr.
**    IF sy-subrc = 0.
**      APPEND VALUE #( stype   = 'S'
**                      feldn_1 = 'BELNR'
**                      slvon_1 = lv_belnrp && lv_gjahrp && lv_buzeip ) TO gt_bselp.
**    ENDIF.

*“BSELK : AP 선택
*계정유형 : K
*계정 : GS_MAIN-LIFNR
    APPEND VALUE #( SERIAL = '0001'
                    ITMNO  = '0001'
                    stype = 'K'
                    agbuk = pa_bukrs
                    agkon = ls_disp-lifnr
                    agkoa = zfb01_k
                    xnops = zfb01_x
                   )  TO gt_bselk.

    SELECT belnr, gjahr, buzei
      FROM bsik
      INTO TABLE @DATA(lt_bsik)
     WHERE bukrs = @pa_bukrs
       AND gjahr = @ls_disp-zfb_pay_zuonr+11(4)
       AND belnr = @ls_disp-zfb_pay_zuonr+1(10)
       AND buzei = @ls_disp-zfb_pay_zuonr+15(3).
    IF sy-subrc = 0.
      DATA ls_bselp  TYPE Zbselp.
      LOOP AT  lt_bsik INTO DATA(ls_bsik).
        LS_BSELP-SERIAL = '0001'.
        LS_BSELP-ITMNO  = '0001'.
        ls_bselp-stype   = 'K'.
        ls_bselp-feldn_1 = 'BELNR'.
        ls_bselp-slvon_1 = ls_bsik-belnr && ls_bsik-gjahr && ls_bsik-buzei .
        APPEND ls_bselp TO gt_bselp.


        GT_BSELP2-FELDN_1 = 'BELNR'.
        GT_BSELP2-SLVON_1 = LS_BSIK-BELNR.
        GT_BSELP2-FELDN_2 = 'BUZEI'.
        GT_BSELP2-SLVON_2 = LS_BSIK-BUZEI.
        GT_BSELP2-ALL_CLEAR = 'X'.
      ENDLOOP.
    ENDIF.

*“BSELP  AP항목 : N건     -> CM내역
***BELNR = GS_MAIN-(ZFB_PAY_)ZUONR+1(17)
***미결항목을 가져올 때는 BSIK 에서
***BUKRS /ZUONR 조건으로 해당하는 항목을 추출하여 구성함
**    CLEAR : lt_bsik[].
**    SELECT belnr, gjahr, buzei
**      FROM bsik
**      INTO TABLE @lt_bsik
**     WHERE bukrs = @pa_bukrs
**       AND rebzj = @ls_disp-zfb_pay_zuonr+11(4)
**       AND rebzg = @ls_disp-zfb_pay_zuonr+1(10)
**       AND rebzz = @ls_disp-zfb_pay_zuonr+15(3).
**    IF sy-subrc = 0.
**      LOOP AT  lt_bsik INTO ls_bsik.
**        ls_bselp-stype   = 'K'.
**        ls_bselp-feldn_1 = 'BELNR'.
**        ls_bselp-slvon_1 = ls_bsik-belnr && ls_bsik-gjahr && ls_bsik-buzei .
**        APPEND ls_bselp TO gt_bselp.
**      ENDLOOP.
**
**    ENDIF.


    APPEND VALUE #( SERIAL = '0001'
                    ITMNO  = '0001'
                    NEWBS  = '50'
                    HKONT  = GS_BANK-ZHKONT_OUT
                    WRBTR  = LS_DISP-DMBTR * 100
                    ) TO GT_BBSEG.



***ZFI_DOC_POSTING
**    CLEAR : lv_bukrs, lv_belnr, lv_gjahr.
**    call function 'ZFI_DOC_POSTING'
**      EXPORTING
**        iv_post_type = 'C'
**        iv_bdc_mode  = p_bdcmd
***       iv_multi_bselk = 'X'
***       IV_MULTI_BWITH = ' '
***       IV_SIMULATION  = ' '
***       IV_MSG_POPUP = ' '
**      IMPORTING
**        ev_bukrs     = lv_bukrs
**        ev_belnr     = lv_belnr
**        ev_gjahr     = lv_gjahr
**      TABLES
**        it_bbkpf     = gt_bbkpf
**        it_bbseg     = gt_bbseg
**        it_bselk     = gt_bselk
**        it_bselp     = gt_bselp
**        et_msg       = gt_msg.
**
***4.	성공, 실패 유뮤에 따라 ZFBT2012 테이블 업데이트 및 ALV 메시지 필드값 반영
***A.	전표 처리 결과, 성공
**    READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
**    IF sy-subrc = 0.  "전표생성



    CLEAR: LV_BUKRS, LV_BELNR, LV_GJAHR.
    CALL FUNCTION 'ZCFI_POSTING_DOCUMENT'
     EXPORTING
       I_RFBIFUNCT           = 'C'
       I_CMODE               = P_BDCMD
     IMPORTING
       E_BUKRS               = LV_BUKRS
       E_BELNR               = LV_BELNR
       E_GJAHR               = LV_GJAHR
*       E_MESSAGE             =
      TABLES
        T_BBKPF               = GT_BBKPF
        T_BBSEG               = GT_BBSEG
*       T_BWITH               =
        T_FIMSG               = GT_MSG
*       T_BBTAX               =
        T_BSELK               = GT_BSELK
        T_BSELP               = GT_BSELP
        T_BSELP2              = GT_BSELP2
*       T_BSELP_2             =
*     EXCEPTIONS
*       NO_POSTING_DATA       = 1
*       ERROR_MODE            = 2
*       POSTING_ERROR         = 3
*       OTHERS                = 4
              .
    IF SY-SUBRC <> 0.
* Implement suitable error handling here
    ENDIF.

    IF LV_BELNR IS NOT INITIAL.

*i.	테이블 업데이트 처리
*ii.  GT_MAIN 업데이트 처리
*1.	상태 = ICON_ERASE
*2.	메시지 = (전표처리 성공 메시지 )
      UPDATE zCfbt2022 SET augbl = lv_belnr
                          aedat = sy-datum
                          aezet = sy-uzeit
                          aenam = sy-uname
                    WHERE tran_date     = ls_disp-tran_date
                      AND tran_cnt      = ls_disp-tran_cnt
                      AND tran_seq      = ls_disp-tran_seq
                      AND bukrs         = pa_bukrs
                      AND gjahr         = ls_disp-tran_date+0(4)
                      AND zfb_pay_zuonr = ls_disp-zfb_pay_zuonr.

**      PERFORM make_message USING ls_msg CHANGING ls_disp-message.

      ls_disp-augbl = lv_belnr.
      ls_disp-status = icon_erase.
    ELSE.

*B.	위 성공메세지가 아닌경우, 메시지 처리 결과 중 ‘E’인 값을 읽음
*상태 = ICON_STATUS_CRITICAL
*i.	메시지 = (전표변경 실패 메시지)
      READ TABLE gt_msg INTO ls_msg WITH KEY msgty = 'E'.
      IF sy-subrc = 0.
        PERFORM make_message USING ls_msg CHANGING ls_disp-message.
      ENDIF.
      ls_disp-status = icon_status_critical.

    ENDIF.

    MODIFY gt_disp FROM ls_disp INDEX ls_row-index.

    CLEAR : gt_bbkpf, gt_bbkpf[], gt_bbseg, gt_bbseg[].
    CLEAR : gt_bselk, gt_bselk[], gt_bselp, gt_bselp[], gt_msg, gt_msg[].
    CLEAR : lv_bukrs, lv_belnr, lv_gjahr.

  ENDLOOP.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_fbra_document
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM make_fbra_document USING  pt_rows TYPE lvc_t_row.

  DATA: ls_disp TYPE ts_disp.
*FI_DOC_RESET_AND_REVERSE
  DATA : lv_stblg TYPE  stblg,
         lv_mcode TYPE  msgty,
         lv_msg   TYPE  bapi_msg.

  LOOP AT pt_rows INTO DATA(ls_row).
    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

    call function 'ZFI_DOC_RESET_AND_REVERSE'
      EXPORTING
        iv_bukrs = pa_bukrs
        iv_belnr = ls_disp-augbl
        iv_gjahr = ls_disp-budat(4)
      IMPORTING
        ev_stblg = lv_stblg
        ev_mcode = lv_mcode
        ev_msg   = lv_msg
      TABLES
        et_msg   = gt_msg.

*4.	성공, 실패 유뮤에 따라 ZFBT2012 테이블 업데이트 및 ALV 메시지 필드값 반영
    IF lv_stblg IS NOT INITIAL.

*A.	전표 처리 결과, 성공
      UPDATE zCfbt2022 SET augbl = ''
                          aedat = sy-datum
                          aezet = sy-uzeit
                          aenam = sy-uname
                    WHERE tran_date     = ls_disp-tran_date
                      AND tran_cnt      = ls_disp-tran_cnt
                      AND tran_seq      = ls_disp-tran_seq
                      AND bukrs         = pa_bukrs
                      AND gjahr         = ls_disp-tran_date+0(4)
                      AND zfb_pay_zuonr = ls_disp-zfb_pay_zuonr.

*ii.  GT_MAIN 업데이트 처리
      ls_disp-augbl = lv_stblg.
      ls_disp-status = icon_erase.
      ls_disp-message = TEXT-m08. "전표 생성에 성공하였습니다.

    ELSE.

*B.	위 성공메세지가 아닌경우, 메시지 처리 결과 중 ‘E’인 값을 읽음
      ls_disp-status = icon_status_critical.
      ls_disp-message = TEXT-m09. "재설정및역분개 실패하였습니다.

    ENDIF.

    MODIFY gt_disp FROM ls_disp INDEX ls_row-index.

    CLEAR : lv_stblg, lv_mcode, lv_msg.

  ENDLOOP.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form umlock_program
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM umlock_program .

  ZCL_CA_UTIL=>process_lock( iv_mode = zca01_d
                                    iv_job = |{ sy-cprog }_{ COND #( WHEN pa_bukrs IS INITIAL THEN '@@' ELSE pa_bukrs ) }| ).

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_bank_master
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_bank_master .

*-- 출금 계좌 정보 추출
  "펌뱅킹 해외송금 처리 대상 계좌정보 추출
  SELECT *
    INTO CORRESPONDING FIELDS OF TABLE gt_bank
    FROM zCfbt0010
   WHERE bukrs = pa_bukrs
     AND banks = gs_t001-land1
     AND zfb_set_outdt = 'O2'.
  IF sy-subrc <> 0.
    MESSAGE s001 DISPLAY LIKE zfb01_e WITH TEXT-m10.
    "펌뱅킹 해외송금 출금계좌가 지정되지 않았습니다(ZFBC0010 펌뱅킹 출금계좌 등록 필요)
    LEAVE LIST-PROCESSING.
  ENDIF.


*-- 펌뱅킹 해외송금 처리 대상 계좌정보 추출
  IF sy-sysid = 'PRD'.
    SELECT SINGLE *
      INTO CORRESPONDING FIELDS OF gs_fee_acct
      FROM zCfbt0010
     WHERE bukrs = pa_bukrs
       AND banks = gs_t001-land1
       AND zfb_set_outdt = 'O3'.
    IF sy-subrc <> 0.
      MESSAGE s001 DISPLAY LIKE zfb01_e WITH TEXT-m11.
      "펌뱅킹 해외송금 수수료 출금계좌가 지정되지 않았습니다(ZFBC0010 펌뱅킹 출금계좌 등록 필요)
      LEAVE LIST-PROCESSING.
    ENDIF.

  ELSE.
    "개발기의 경우, 다중테스트 계좌 부여가 불가하여 펌뱅킹 원화계좌 지정
    SELECT SINGLE *
      INTO CORRESPONDING FIELDS OF gs_fee_acct
      FROM zCfbt0010
     WHERE bukrs = pa_bukrs
       AND banks = gs_t001-land1
       AND zfb_set_outdt = 'O1'.
    IF sy-subrc <> 0.
      MESSAGE s001 DISPLAY LIKE zfb01_e WITH TEXT-m11.
      "펌뱅킹 해외송금 수수료 출금계좌가 지정되지 않았습니다(ZFBC0010 펌뱅킹 출금계좌 등록 필요)
      LEAVE LIST-PROCESSING.
    ENDIF.

  ENDIF.



*-- 이체차수 추출
  CLEAR gv_trcnt.
  SELECT SINGLE MAX( tran_cnt )
    FROM zCfbt2020
    INTO @gv_trcnt
   WHERE tran_date = @pa_date.

  gv_trcnt += 1.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_rb_tra
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_rb_tra .

*.
*. AP 지급대상 추출 : zCfbt1110 / BSIK  추출( 펌뱅킹 전송이력은 제외 )
  SELECT a~*,
         c~name1,
         c~land1,
**         t~landx,
         c~ort01,
         c~stras
    FROM zCfbt1110 AS a INNER JOIN bsik AS b
                               ON a~bukrs = b~bukrs
                              AND a~zuonr = b~zuonr
                              AND a~belnr = b~belnr
                              AND a~gjahr = b~gjahr
                              AND a~buzei = b~buzei
                       LEFT OUTER JOIN lfa1 AS c
                               ON a~lifnr = c~lifnr
**                       LEFT OUTER JOIN t005t AS t
**                               ON c~land1 = t~land1
   WHERE NOT EXISTS ( SELECT *
                        FROM zCfbt2020
                       WHERE bukrs = a~bukrs
                         AND zfb_pay_zuonr = a~zuonr
                         AND NOT ( zfb_pay_stat = 'R' OR
                                   zfb_pay_stat = 'D' ) )
     AND a~bukrs EQ @pa_bukrs
     AND a~kidno EQ @pa_date
     AND a~bschl EQ '31'
     AND a~zlsch IN @so_zlsch
     AND B~WAERS NE 'KRW'
**     AND t~spras EQ 'E'
    ORDER BY a~waers, a~lifnr, a~netdt, a~zuonr
    INTO CORRESPONDING FIELDS OF TABLE @gt_ap.

  IF gt_ap[] IS INITIAL.
    MESSAGE s003 DISPLAY LIKE zfb01_e.
    "조건에 맞는 데이터가 존재하지 않습니다.
    EXIT.
  ENDIF.


*. Credit Memo 추출 : zCfbt1110 / BSIK  추출( 펌뱅킹 전송이력은 제외 )
  SELECT a~*, b~rebzg AS rebzgc, b~rebzj AS rebzjc, b~rebzz AS rebzzc
    FROM zCfbt1110 AS a INNER JOIN bsik_view AS b
                               ON a~bukrs = b~bukrs
                              AND a~zuonr = b~zuonr
                              AND a~belnr = b~belnr
                              AND a~gjahr = b~gjahr
                              AND a~buzei = b~buzei
                        LEFT JOIN lfa1 AS c
                               ON a~lifnr = c~lifnr
   WHERE NOT EXISTS ( SELECT *
                        FROM zCfbt2020
                       WHERE bukrs = a~bukrs
                         AND zfb_pay_zuonr = a~zuonr
                         AND NOT ( zfb_pay_stat = 'R' OR
                                   zfb_pay_stat = 'D' ) )
     AND a~bukrs EQ @pa_bukrs
     AND a~kidno EQ @pa_date
     AND a~zlsch IN @so_zlsch
     AND a~shkzg EQ @zfb01_s
     AND a~rebzg IS NOT INITIAL
    ORDER BY a~gjahr, a~zuonr, a~belnr, a~buzei
    INTO CORRESPONDING FIELDS OF TABLE @gt_cm.



*2-4. GT_AP 를 LOOP 하면서 ALV 조회에 대한 GT_MAIN 데이터를 구성한다.
  DATA lv_cnt TYPE i.  "카운트 처리 변수
  DATA lv_tbx TYPE i.
  DATA lv_addr(105).

  LOOP AT gt_ap INTO DATA(ls_ap).
    MOVE-CORRESPONDING ls_ap TO gs_disp.



    gs_disp-status        = icon_led_inactive.
    gs_disp-tran_date     = ls_ap-kidno.
    gs_disp-tran_cnt      = gv_trcnt.
    lv_tbx += 1.
    gs_disp-tran_seq      = lv_tbx.                     "지급 일련번호(0001-9999)
    gs_disp-zfb_pay_zuonr = ls_ap-zuonr.

    "- 해외송금 정보
    gs_disp-sendflag      = '1'.                        "해외송금 지시자
    gs_disp-oth_nat_code    = ls_ap-banks.              "상대국 코드
    gs_disp-rev_biccode     = ls_ap-bankl.              "수취인은행코드(BIC Code)
    gs_disp-receiveraccount = ls_ap-zfb_bankn.          "수취인 계좌번호
    gs_disp-arrreceiver     = ls_ap-name1.              "수취인명(영문)

    "- 수취인 주소 지정
    lv_addr =  ls_ap-stras && `, ` && ls_ap-ort01 && `, ` && ls_ap-landx.
    gs_disp-receiveraddr1  = lv_addr+0(35).
    gs_disp-receiveraddr2  = lv_addr+35(35).
    gs_disp-receiveraddr3  = lv_addr+70(35).

    "- 출금계좌  정보
    CLEAR gs_bank.
    READ TABLE gt_bank INTO gs_bank WITH KEY waers = gs_disp-waers.
    IF sy-subrc = 0.
      gs_disp-outbankcd       = gs_bank-bankl.          "출금은행
      gs_disp-outacctno       = gs_bank-zfb_bankn.      "출금계좌

      gs_disp-feegubun        = '2'.                    "수수료부담자(1: 수취인 / 2: 송금인)
      gs_disp-fgn_exp_acnt    = '2'.                    "수수료 계좌 구분(1: 출금계좌 / 2: 수수료인출계좌)
      gs_disp-exp_issamt_acnt = gs_fee_acct-zfb_bankn.  "수수료 인출계좌 지정
      gs_disp-arrsender       = gv_arrsender.           "송금인명(영문)

    ELSE.
      MESSAGE s001 DISPLAY LIKE zfb01_e WITH TEXT-m10.
      "펌뱅킹 해외송금 출금계좌가 지정되지 않았습니다(ZFBC0010 계좌관리 필요)
      gv_exit   = abap_true.
      EXIT.

    ENDIF.

    "지급사유
    gs_disp-sup_cau_code = gt_master[ 1 ]-cd_code.

    "- 출금금액의 경우, GS_AP-WRBTR 금액에서 GT_CM에서 송장참조번호 기준으로 금액을 차감처리
    "이때, ‘송장참조 여부’ 필드에 카운트 처리할 값을 같이 지정한다.
    gs_disp-outamt = ls_ap-wrbtr.
    LOOP AT gt_cm INTO DATA(ls_cm) WHERE rebzgc = ls_ap-belnr
                                     AND rebzjc = ls_ap-gjahr
                                     AND rebzzc = ls_ap-buzei.

      "출금액 계산
      gs_disp-outamt = ls_cm-wrbtr + gs_disp-outamt.
      lv_cnt += 1.

      "Insert 처리를 위한 데이터 가공
      ls_cm-tran_date     = gs_disp-tran_date.
      ls_cm-tran_cnt      = gs_disp-tran_cnt.
      ls_cm-tran_seq      = gs_disp-tran_seq.
      ls_cm-zfb_pay_zuonr = gs_disp-zfb_pay_zuonr.
      MODIFY gt_cm FROM ls_cm.
    ENDLOOP.

    gs_disp-cm_cnt = COND #( WHEN lv_cnt IS NOT INITIAL THEN |{ '총' }{ lv_cnt + 1 }{ '건' }|  ELSE '' ).
    gs_disp-arrmoney    = gs_disp-outamt.   "해외송금(외화금액)
    gs_disp-arrcurrency = gs_disp-waers.    "해외송금통화

    APPEND gs_disp TO gt_disp. CLEAR : gs_disp, lv_cnt, lv_addr.

  ENDLOOP.





ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_rb_dis
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_rb_dis .

*.
  DATA lv_cnt TYPE i.

*. 펌뱅킹 이체내역 Header 데이터 추출
  SELECT a~tran_date,
         a~tran_cnt,
         a~tran_seq,
         a~bukrs,
         a~gjahr,
         a~zfb_pay_zuonr,
         a~zfb_pay_stat,
         a~outbankcd,
         a~outacctno,
         a~feegubun,
         a~arrreceiver,
         a~receiveraccount,
         a~rev_biccode,
         a~receiveraddr1,
         a~receiveraddr2,
         a~receiveraddr3,
         a~addinform1,
         a~oth_nat_code,
         a~sup_cau_code,
         a~spass_bank11,
         a~spass_bank21,
         a~spass_bank31,
         a~send_date,
         a~send_time,

         CAST( a~arrmoney AS CURR( 23, 2 ) ) AS arrmoney,
         a~arrcurrency,
         CAST( a~arrmoney AS CURR( 23, 2 ) ) AS outamt,   "내부처리목적 출금금액
         a~arrcurrency AS waers,

         c~vblnr,
         c~augbl
  FROM zCfbt2020 AS a INNER JOIN zCfbt2022 AS c
                               ON a~tran_date = c~tran_date
                              AND a~tran_cnt = c~tran_cnt
                              AND a~tran_seq = c~tran_seq
                              AND a~bukrs = c~bukrs
                              AND a~zfb_pay_zuonr = c~zfb_pay_zuonr
   WHERE a~bukrs     EQ @pa_bukrs
     AND a~tran_date EQ @pa_date
     AND a~tran_cnt  IN @so_cnt
     AND a~tran_seq  IS NOT INITIAL
    INTO TABLE @DATA(lt_disp).

  IF lt_disp[] IS INITIAL.
    MESSAGE s003 DISPLAY LIKE zfb01_e.
    EXIT.
  ENDIF.


*. 펌뱅킹 이체내역 Detail 데이터 추출
  SELECT d~*, m~name1
    FROM zCfbt2021 AS d INNER JOIN @lt_disp AS h
                                    ON d~tran_date     = h~tran_date
                                   AND d~tran_cnt      = h~tran_cnt
                                   AND d~tran_seq      = h~tran_seq
                                   AND d~bukrs         = h~bukrs
                                   AND d~zfb_pay_zuonr = h~zfb_pay_zuonr
                       INNER JOIN lfa1 AS m
                                    ON d~lifnr         = m~lifnr
    INTO CORRESPONDING FIELDS OF TABLE @gt_2021.

  SORT gt_2021 BY zfb_pay_zuonr
                  wrbtr DESCENDING
                  belnr.


*.
  LOOP AT lt_disp INTO DATA(ls_data).
    MOVE-CORRESPONDING ls_data TO gs_disp.

    gs_disp-status = COND #( WHEN gs_disp-zfb_pay_stat = 'X' THEN icon_transfer
                             WHEN gs_disp-zfb_pay_stat = 'T' THEN icon_failure
                             WHEN gs_disp-zfb_pay_stat = 'V' THEN icon_led_yellow
                             WHEN gs_disp-zfb_pay_stat = 'O' THEN icon_led_green
                             WHEN gs_disp-zfb_pay_stat = 'R' THEN icon_led_red
                             WHEN gs_disp-zfb_pay_stat = 'D' THEN icon_no_status
                                                             ELSE ''   ).
    "금액 ALV 컨버팅
    CALL FUNCTION 'CURRENCY_AMOUNT_IDOC_TO_SAP'
      EXPORTING
        currency    = gs_disp-waers
        idoc_amount = gs_disp-outamt
      IMPORTING
        sap_amount  = gs_disp-outamt.

    "Detail 정보
    CLEAR lv_cnt.
    LOOP AT gt_2021 INTO DATA(ls_2021)
      WHERE tran_date     = ls_data-tran_date
        AND tran_cnt      = ls_data-tran_cnt
        AND tran_seq      = ls_data-tran_seq
        AND zfb_pay_zuonr = ls_data-zfb_pay_zuonr.

      "합산 건수 카운팅
      lv_cnt   += 1.

      "지급정보 Detail 지정
      IF lv_cnt = 1.
        MOVE-CORRESPONDING ls_2021 TO gs_disp.
      ENDIF.
    ENDLOOP.

    gs_disp-cm_cnt = COND #( WHEN lv_cnt > 1 THEN |{ '총' }{ lv_cnt }{ '건' }|  ELSE '' ).

    APPEND gs_disp TO gt_disp.    CLEAR : gs_disp.

  ENDLOOP.




ENDFORM.
*&---------------------------------------------------------------------*
*& Form validation_data_tran
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> GT_DATA
*&      --> LV_CHK
*&---------------------------------------------------------------------*
FORM validation_data_tran  USING    pt_data  TYPE  tt_disp
                                    pv_chk.
*.
  DATA: lv_err_cnt TYPE i,
        lv_msg     TYPE char255.

*. Validation 이체대상 전송
  LOOP AT pt_data INTO DATA(ls_data).
    "지급사유명 지정
    READ TABLE gt_master INTO DATA(ls_master) WITH KEY cd_code = ls_data-sup_cau_code.
    IF sy-subrc = 0.
      ls_data-sup_cau = ls_master-cd_text.
    ENDIF.

    "1원 초과 여부 검증
    IF ls_data-outamt < 0.
      lv_err_cnt += 1.
    ENDIF.
  ENDLOOP.

*.
  IF lv_err_cnt IS NOT INITIAL.
    pv_chk = abap_true.
    lv_msg = '이체대상 중 1원 미만의 금액이 총 ' && lv_err_cnt && '건 존재합니다.'.
    MESSAGE i000 WITH lv_msg.
    EXIT.
  ENDIF.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form validation_tran_data
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_INDEX
*&      --> LV_CHK
*&---------------------------------------------------------------------*
FORM validation_tran_data  USING pt_rows TYPE lvc_t_row
                                 pv_chk.


**  DATA: lv_err_cnt TYPE i,
**        lv_msg     TYPE char255.
**
***. Validation 이체대상 전송
**  LOOP AT pt_data INTO DATA(ls_data).
**    "지급사유명 지정
**    READ TABLE gt_master INTO DATA(ls_master) WITH KEY cd_code = ls_data-sup_cau_code.
**    IF sy-subrc = 0.
**      ls_data-sup_cau = ls_master-cd_text.
**    ENDIF.
**
**    "1원 초과 여부 검증
**    IF ls_data-outamt < 0.
**      lv_err_cnt += 1.
**    ENDIF.
**  ENDLOOP.
**
***.
**  IF lv_err_cnt IS NOT INITIAL.
**    pv_chk = abap_true.
**    lv_msg = '이체대상 중 1원 미만의 금액이 총 ' && lv_err_cnt && '건 존재합니다.'.
**    MESSAGE i000 WITH lv_msg.
**    EXIT.
**  ENDIF.

*.
  DATA: ls_disp TYPE ts_disp.
  DATA: lv_err_cnt TYPE i,
        lv_msg     TYPE char255.

*.
  LOOP AT pt_rows INTO DATA(ls_row).
    CLEAR ls_disp.
    ls_disp = gt_disp[ ls_row-index ].

    "지급사유코드 : 명칭 지정
    READ TABLE gt_master INTO DATA(ls_master) WITH KEY cd_code = ls_disp-sup_cau_code.
    IF sy-subrc = 0.
      ls_disp-sup_cau = ls_master-cd_text.
    ENDIF.

    "1원 초과 여부 검증
    IF ls_disp-outamt <= 0.
      lv_err_cnt    += 1.
      ls_disp-status  = icon_led_red.
      ls_disp-message = '이체대상의 금액이 0원 이하입니다.'.
    ENDIF.

    MODIFY gt_disp FROM ls_disp INDEX ls_row-index.

  ENDLOOP.

*.
  IF lv_err_cnt IS NOT INITIAL.
    pv_chk = abap_true.
    lv_msg = '이체대상 중 1원 미만의 금액이 총 ' && lv_err_cnt && '건 존재합니다.'.
    MESSAGE i000 WITH lv_msg.
    EXIT.
  ENDIF.


ENDFORM.
