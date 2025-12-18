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

*. FirmBanking 원화이체 대상 지급방법 설정
  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_A )  TO so_zlsch.
  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_T )  TO so_zlsch.
**  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_e )  TO so_zlsch.
**  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_f )  TO so_zlsch.

*. FirmBanking 개별이체 대상
  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_A )  TO gr_inv.
  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_T )  TO gr_inv.
**  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_e )  TO gr_inv.

*. FirmBanking 합산이체 대상
  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_A )  TO gr_col.
  APPEND VALUE #( sign = zfb01_i option = zfb01_eq low = zfb01_T )  TO gr_col.

  IF PA_BUKRS IS INITIAL.
    PA_BUKRS = 'CTDF'.
  ENDIF.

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

*  grf_util = NEW zcl_ca_common_util( ).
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

  ZCL_CA_GRID_TOOL=>authority_check( EXPORTING iv_bukrs = pa_bukrs
                                       RECEIVING rv_subrc = DATA(lv_subrc) ).
  IF lv_subrc NE 0.
    LEAVE PROGRAM.
  ELSE.
    CLEAR gs_t001.
    SELECT SINGLE *
      FROM t001
      INTO gs_t001
     WHERE bukrs = pa_bukrs.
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
  DATA: lt_em TYPE tt_em,
        ls_em TYPE ts_em.
  DATA: ls_data TYPE ts_disp.


*-- 1) zcfbt2010  [FB] 원화지급이체 FirmBanking Header : Insert
  TRY.
      INSERT zcfbt2010 FROM TABLE @( VALUE #( FOR _s_data IN gt_data
                                            ( VALUE #( BASE CORRESPONDING #( _s_data )
                                                       bukrs = pa_bukrs
                                                       gjahr = _s_data-tran_date+0(4)
                                                       zfb_pay_stat = 'X'
                                                       outamt = _s_data-outamt * 100
                                                       outdesc = _s_data-zfb_pay_zuonr
                                                       indesc = gs_t001-butxt(20)
                                                       inownernm = _s_data-depositor
                                                       memo = _s_data-tran_cnt && _s_data-tran_seq && '_' && _s_data-sgtxt
                                                       tran_key = 'PAYMENT_BC_' &&
                                                                  _s_data-tran_date && _s_data-tran_cnt && _s_data-tran_seq
                                                       erdat = sy-datum
                                                       erzet = sy-uzeit
                                                       ernam = sy-uname ) ) ) ).
    CATCH cx_root.
      ROLLBACK WORK.
      MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m01. "이체 내역 전송에 실패했습니다.
      EXIT.
  ENDTRY.


*-- 2) zcfbt2011  [FB] 원화지급이체 FirmBanking Detail  : Insert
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
      INSERT zcfbt2011 FROM TABLE @( VALUE #( FOR _s_ap IN lt_ap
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
      INSERT zcfbt2011 FROM TABLE @( VALUE #( FOR _s_cm IN lt_cm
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


***     2.3> GT_EM : 합산지급대상 미결항목(임직원지급)
**  TRY.
**      "선택된 이체대상의 임직원 미결항목 지정
**      CLEAR: ls_data, ls_em, lt_em.
**      LOOP AT gt_data INTO ls_data.
**        LOOP AT gt_em INTO ls_em WHERE zuonr = ls_data-zfb_pay_zuonr.
**          ls_em-tran_date     = ls_data-tran_date.
**          ls_em-tran_cnt      = ls_data-tran_cnt.
**          ls_em-tran_seq      = ls_data-tran_seq.
**          ls_em-zfb_pay_zuonr = ls_data-zfb_pay_zuonr.
**
**          APPEND ls_em TO lt_em.
**        ENDLOOP.
**      ENDLOOP.
**
**      "Insert
**      INSERT zcfbt2011 FROM TABLE @( VALUE #( FOR _s_em IN lt_em
**                                            ( VALUE #( BASE CORRESPONDING #( _s_em )
**                                                       bukrs = pa_bukrs
**                                                       erdat = sy-datum
**                                                       erzet = sy-uzeit
**                                                       ernam = sy-uname ) ) ) ).
**    CATCH cx_root.
**      ROLLBACK WORK.
**      MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m01. "Data insert error.
**      EXIT.
**  ENDTRY.


*-- 3)  zcfbt2012 zcfbt2010 테이블에 저장되는 키값 기준으로 동일하게 데이터를 구성.
*( 전표이력 관리를 위한 테이블임 )
  TRY.
      INSERT zcfbt2012 FROM TABLE @( VALUE #( FOR _s_data IN gt_data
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
                    blart = 'K6'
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
    call function 'ZCFI_DOCUMENT_POSTING'
      EXPORTING
        i_post_type = 'C'
        i_bdc_mode  = p_bdcmd
      TABLES
        t_bbkpf     = gt_bbkpf
        t_bbseg     = gt_bbseg
        t_MESSTAB   = gt_msg.

    READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
    IF sy-subrc = 0.  "전표생성
*      전표가 성공인 경우,
      ls_disp-vblnr = ls_msg-msgv1.
      PERFORM make_message USING ls_msg CHANGING ls_disp-message.
*
*      zcfbt2012 테이블에서 해당하는 아래의 필드 값에 대해 update(modify) 처리 한다.
      UPDATE zcfbt2012 SET vblnr = ls_disp-vblnr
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


*  LOOP AT gt_data INTO DATA(gs_data).
*
**“BKPF
*    APPEND VALUE #( tcode = 'FB01'
*                    bukrs = pa_bukrs
*                    blart = 'T2'
*                    waers = gs_t001-waers
*                    bktxt = '출금' && gs_data-zfb_pay_zuonr
*                    budat = gs_data-tran_date
*                    bldat = gs_data-tran_date )  TO gt_bbkpf.
*
**“LINE : 출금
*    APPEND VALUE #( newbs = '50'
*                    newko = gs_bank-hkont
*                    wrbtr = gs_data-outamt    "gs_data-wrbtr
*                    sgtxt = '집금' && gs_data-zfb_pay_zuonr
*                    valut = gs_data-tran_date )  TO gt_bbseg.
**“LINE : 출금가계정
*    APPEND VALUE #( newbs = '40'
*                    newko = gs_bank-zhkont_out
*                    wrbtr = gs_data-outamt    "gs_data-wrbtr
*                    sgtxt = '출금' && gs_data-zfb_pay_zuonr
*                    zuonr = gs_data-zfb_pay_zuonr )  TO gt_bbseg.
*
**ZFI_DOC_POSTING
*    CALL FUNCTION 'ZFI_DOC_POSTING'
*      EXPORTING
*        iv_post_type = 'C'
*        iv_bdc_mode  = p_bdcmd
*      TABLES
*        it_bbkpf     = gt_bbkpf
*        it_bbseg     = gt_bbseg
*        et_msg       = gt_msg.
*
*    READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
*    IF sy-subrc = 0.  "전표생성
**      전표가 성공인 경우,
*      gs_data-vblnr = ls_msg-msgv1.
*      PERFORM make_message USING ls_msg CHANGING gs_data-message.
**
**      zcfbt2012 테이블에서 해당하는 아래의 필드 값에 대해 update(modify) 처리 한다.
*      UPDATE zcfbt2012 SET vblnr = gs_data-vblnr
*                          aedat = sy-datum
*                          aezet = sy-uzeit
*                          aenam = sy-uname
*                    WHERE tran_date     = gs_data-tran_date
*                      AND tran_cnt      = gs_data-tran_cnt
*                      AND tran_seq      = gs_data-tran_seq
*                      AND bukrs         = pa_bukrs
*                      AND gjahr         = gs_data-tran_date+0(4)
*                      AND zfb_pay_zuonr = gs_data-zfb_pay_zuonr.
*
*      COMMIT WORK.
*    ELSE.
**      전표가 실패인 경우, 전표 처리 결과 메시지 구성
*      READ TABLE gt_msg INTO ls_msg WITH KEY msgty = 'E'.
*      IF sy-subrc = 0.
*        PERFORM make_message USING ls_msg CHANGING gs_data-message.
*      ENDIF.
*
*    ENDIF.
*
*    DATA ls_inx TYPE syindex.
*    PERFORM get_index USING gs_data-tran_date
*                            gs_data-tran_cnt
*                            gs_data-tran_seq
*                            gs_data-zfb_pay_zuonr
*                            gs_data-belnr
*                            gs_data-gjahr
*                            gs_data-buzei
*                   CHANGING ls_inx.
*
*    MODIFY gt_disp FROM gs_data INDEX ls_inx
*                                TRANSPORTING vblnr message.
*
*    CLEAR : gt_bbkpf, gt_bbkpf[], gt_bbseg, gt_bbseg[], gt_msg, gt_msg[].
*
*  ENDLOOP.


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

*      zcfbt2012 테이블에서 해당하는 아래의 필드 값에 대해 update(modify) 처리 한다.
      UPDATE zcfbt2012 SET vblnr = space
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

*  LOOP AT gt_data INTO DATA(gs_data).
*
*    CALL FUNCTION 'ZFI_DOC_REVERSE'
*      EXPORTING
*        iv_bukrs = pa_bukrs
*        iv_belnr = gs_data-vblnr  "belnr
*        iv_gjahr = gs_data-budat(4)
*      IMPORTING
*        ev_stblg = lv_stblg
*        ev_mcode = lv_mcode
*        ev_msg   = lv_msg.
*
*
*    IF lv_stblg IS NOT INITIAL.  "전표생성
**     역분개 성공인 경우
*      gs_data-vblnr = space.
*      gs_data-message = TEXT-m07.  "'전표 생성에 성공하였습니다.
*
**      zcfbt2012 테이블에서 해당하는 아래의 필드 값에 대해 update(modify) 처리 한다.
*      UPDATE zcfbt2012 SET vblnr = space
*                          aedat = sy-datum
*                          aezet = sy-uzeit
*                          aenam = sy-uname
*                    WHERE tran_date     = gs_data-tran_date
*                      AND tran_cnt      = gs_data-tran_cnt
*                      AND tran_seq      = gs_data-tran_seq
*                      AND bukrs         = pa_bukrs
*                      AND gjahr         = gs_data-tran_date+0(4)
*                      AND zfb_pay_zuonr = gs_data-zfb_pay_zuonr.
*
*      COMMIT WORK.
*
*    ELSE.
**     역분개 실패인 경우
*      gs_data-message = lv_msg.
*
*    ENDIF.
*
*    DATA ls_inx TYPE syindex.
*    PERFORM get_index USING gs_data-tran_date
*                            gs_data-tran_cnt
*                            gs_data-tran_seq
*                            gs_data-zfb_pay_zuonr
*                            gs_data-belnr
*                            gs_data-gjahr
*                            gs_data-buzei
*                   CHANGING ls_inx.
*
*    MODIFY gt_disp FROM gs_data INDEX ls_inx
*                                TRANSPORTING vblnr message.
*    CLEAR : lv_stblg, lv_mcode, lv_msg.
*
*  ENDLOOP.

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

  CLEAR: GT_ZBKPF, GT_ZBKPF[], GT_ZBSEG, GT_ZBSEG[].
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
                    bldat = ls_disp-tran_date )  TO gt_Zbkpf.

***“BSELK : 출금가계정 선택
***계정유형 : S
***계정 : GS_BANK-ZHKONT_OUT.
**    APPEND VALUE #( SERIAL = '0001'
**                    ITMNO  = '0001' " L_ITMNO
**                    agbuk = pa_bukrs
**                    agkon = gs_bank-zhkont_out
**                    agkoa = zfb01_s
**                    xnops = abap_true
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
**      APPEND VALUE #( SERIAL  = '0001'
**                      ITMNO   = '0001'
**                      stype   = 'S'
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

    CLEAR: GT_BSELP2, GT_BSELP2[].
    SELECT belnr, gjahr, buzei, HBKID, HKTID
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
        APPEND GT_BSELP2.


        CLEAR gs_bank.

        SELECT SINGLE *
          INTO CORRESPONDING FIELDS OF gs_bank
          FROM zCfbt0010
         WHERE bukrs = pa_bukrs
           AND banks = gs_t001-land1
           AND HBKID = LS_BSIK-HBKID
           AND HKTID = LS_BSIK-HKTID
           AND zfb_set_outdt = 'O1'.
      ENDLOOP.
    ENDIF.

***“BSELP  AP항목 : N건     -> CM내역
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
**    ENDIF.


*계정유형 : S
*계정 : GS_BANK-ZHKONT_OUT.
    APPEND VALUE #( SERIAL = '0001'
                    ITMNO  = '0001'
                    NEWBS  = '50'
                    HKONT  = GS_BANK-ZHKONT_OUT
                    WRBTR  = LS_DISP-DMBTR * 100

                    )  TO GT_ZBSEG.




    CLEAR: LV_BUKRS, LV_BELNR, LV_GJAHR.
    CALL FUNCTION 'ZCFI_POSTING_DOCUMENT'
     EXPORTING
       I_RFBIFUNCT           = 'C'
       I_CMODE               = P_BDCMD
     IMPORTING
       E_BUKRS               = LV_BUKRS
       E_BELNR               = LV_BELNR
       E_GJAHR               = LV_GJAHR
**       E_MESSAGE             =
      TABLES
        T_BBKPF               = GT_ZBKPF
        T_BBSEG               = GT_ZBSEG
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
*     Implement suitable error handling here
    ENDIF.


*4.	성공, 실패 유뮤에 따라 zcfbt2012 테이블 업데이트 및 ALV 메시지 필드값 반영
*A.	전표 처리 결과, 성공
**    READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
**    IF sy-subrc = 0.  "전표생성

    IF LV_BELNR IS NOT INITIAL.

*i.	테이블 업데이트 처리
*ii.  GT_MAIN 업데이트 처리
*1.	상태 = ICON_ERASE
*2.	메시지 = (전표처리 성공 메시지 )
      UPDATE zcfbt2012 SET augbl = lv_belnr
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

      ls_disp-augbl  = lv_belnr.
      ls_disp-status = icon_complete.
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










**
**  DATA: ls_disp TYPE ts_disp.
**
**  DATA lv_bukrs       TYPE bukrs.
**  DATA lv_belnr       TYPE belnr_d.
**  DATA lv_gjahr       TYPE gjahr.
**
**  LOOP AT pt_rows INTO DATA(ls_row).
**    CLEAR ls_disp.
**    ls_disp = gt_disp[ ls_row-index ].
**
***A.	반제처리 시, BUKRS / ZFB_PAY_ZUONR 의 값을 기준으로 BSIS에서 출금가계정에 대한 미결내역,
*** BSIK 에서 채무에 대한 미결항목을 추출하여 구성한다.
**
***“BKPF
**    APPEND VALUE #( tcode = 'FB05'
**                    bukrs = pa_bukrs
**                    blart = 'ZP'
**                    waers = gs_t001-waers
**                    auglv = 'UMBUCHNG'
**                    bktxt = '출금반제' && ls_disp-zfb_pay_zuonr
**                    budat = ls_disp-tran_date
**                    bldat = ls_disp-tran_date )  TO gt_bbkpf.
**
***“BSELK : 출금가계정 선택
***계정유형 : S
***계정 : GS_BANK-ZHKONT_OUT.
**    APPEND VALUE #( agbuk = pa_bukrs
**                    agkon = gs_bank-zhkont_out
**                    agkoa = zfb01_s
**                    xnops = abap_true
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
**
***“BSELK : AP 선택
***계정유형 : K
***계정 : GS_MAIN-LIFNR
**    APPEND VALUE #( stype = 'K'
**                    agbuk = pa_bukrs
**                    agkon = ls_disp-lifnr
**                    agkoa = zfb01_k
**                    xnops = zfb01_x
**                   )  TO gt_bselk.
**
**    SELECT belnr, gjahr, buzei
**      FROM bsik
**      INTO TABLE @DATA(lt_bsik)
**     WHERE bukrs = @pa_bukrs
**       AND gjahr = @ls_disp-zfb_pay_zuonr+11(4)
**       AND belnr = @ls_disp-zfb_pay_zuonr+1(10)
**       AND buzei = @ls_disp-zfb_pay_zuonr+15(3).
**    IF sy-subrc = 0.
**      DATA ls_bselp  TYPE bselp.
**      LOOP AT  lt_bsik INTO DATA(ls_bsik).
**        ls_bselp-stype   = 'K'.
**        ls_bselp-feldn_1 = 'BELNR'.
**        ls_bselp-slvon_1 = ls_bsik-belnr && ls_bsik-gjahr && ls_bsik-buzei .
**        APPEND ls_bselp TO gt_bselp.
**      ENDLOOP.
**    ENDIF.
**
***“BSELP  AP항목 : N건     -> CM내역
***BELNR = GS_MAIN-(ZFB_PAY_)ZUONR+1(17)
***미결항목을 가져올 때는 BSIK 에서
***BUKRS /ZUONR 조건으로 해당하는 항목을 추출하여 구성함
**    CLEAR: GT_BSELP2, GT_BSELP2[].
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
**
****        GT_BSELP2-STYPE = 'K'.
**        GT_BSELP2-FELDN_1 = 'BELNR'.
**        GT_BSELP2-SLVON_1 = LS_BSIK-BELNR.
**        GT_BSELP2-FELDN_2 = 'BUZEI'.
**        GT_BSELP2-SLVON_2 = LS_BSIK-BUZEI.
**        GT_BSELP2-ALL_CLEAR = 'X'.
**        APPEND GT_BSELP2.
**      ENDLOOP.
**
**    ENDIF.
**
**
**    CLEAR: LV_BUKRS, LV_BELNR, LV_GJAHR.
**    CALL FUNCTION 'ZCFI_POSTING_DOCUMENT'
**     EXPORTING
**       I_RFBIFUNCT           = 'C'
**       I_CMODE               = P_BDCMD
**     IMPORTING
**       E_BUKRS               = LV_BUKRS
**       E_BELNR               = LV_BELNR
**       E_GJAHR               = LV_GJAHR
****       E_MESSAGE             =
**      TABLES
**        T_BBKPF               = GT_BBKPF
**        T_BBSEG               = GT_BBSEG
***       T_BWITH               =
***       T_FIMSG               =
***       T_BBTAX               =
**       T_BSELK               = GT_BSELK
**       T_BSELP               = GT_BSELP
**       T_BSELP2              = GT_BSELP2
***       T_BSELP_2             =
***     EXCEPTIONS
***       NO_POSTING_DATA       = 1
***       ERROR_MODE            = 2
***       POSTING_ERROR         = 3
***       OTHERS                = 4
**              .
**    IF SY-SUBRC <> 0.
***     Implement suitable error handling here
**    ENDIF.
**
**
*****ZFI_DOC_POSTING
****    CLEAR : lv_bukrs, lv_belnr, lv_gjahr.
****    call function 'ZFI_DOC_POSTING'
****      EXPORTING
****        iv_post_type = 'C'
****        iv_bdc_mode  = p_bdcmd
*****       iv_multi_bselk = 'X'
*****       IV_MULTI_BWITH = ' '
*****       IV_SIMULATION  = ' '
*****       IV_MSG_POPUP = ' '
****      IMPORTING
****        ev_bukrs     = lv_bukrs
****        ev_belnr     = lv_belnr
****        ev_gjahr     = lv_gjahr
****      TABLES
****        it_bbkpf     = gt_bbkpf
****        it_bbseg     = gt_bbseg
****        it_bselk     = gt_bselk
****        it_bselp     = gt_bselp
****        et_msg       = gt_msg.
**
***4.	성공, 실패 유뮤에 따라 zcfbt2012 테이블 업데이트 및 ALV 메시지 필드값 반영
***A.	전표 처리 결과, 성공
**    READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
**    IF sy-subrc = 0.  "전표생성
**
***i.	테이블 업데이트 처리
***ii.  GT_MAIN 업데이트 처리
***1.	상태 = ICON_ERASE
***2.	메시지 = (전표처리 성공 메시지 )
**      UPDATE zcfbt2012 SET augbl = lv_belnr
**                          aedat = sy-datum
**                          aezet = sy-uzeit
**                          aenam = sy-uname
**                    WHERE tran_date     = ls_disp-tran_date
**                      AND tran_cnt      = ls_disp-tran_cnt
**                      AND tran_seq      = ls_disp-tran_seq
**                      AND bukrs         = pa_bukrs
**                      AND gjahr         = ls_disp-tran_date+0(4)
**                      AND zfb_pay_zuonr = ls_disp-zfb_pay_zuonr.
**
**      PERFORM make_message USING ls_msg CHANGING ls_disp-message.
**
**      ls_disp-augbl  = lv_belnr.
**      ls_disp-status = icon_complete.
**    ELSE.
**
***B.	위 성공메세지가 아닌경우, 메시지 처리 결과 중 ‘E’인 값을 읽음
***상태 = ICON_STATUS_CRITICAL
***i.	메시지 = (전표변경 실패 메시지)
**      READ TABLE gt_msg INTO ls_msg WITH KEY msgty = 'E'.
**      IF sy-subrc = 0.
**        PERFORM make_message USING ls_msg CHANGING ls_disp-message.
**      ENDIF.
**      ls_disp-status = icon_status_critical.
**
**    ENDIF.
**
**    MODIFY gt_disp FROM ls_disp INDEX ls_row-index.
**
**    CLEAR : gt_bbkpf, gt_bbkpf[], gt_bbseg, gt_bbseg[].
**    CLEAR : gt_bselk, gt_bselk[], gt_bselp, gt_bselp[], gt_msg, gt_msg[].
**    CLEAR : lv_bukrs, lv_belnr, lv_gjahr.
**
**  ENDLOOP.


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


    CALL FUNCTION 'J_1B_FBRA_POSTING_AUFRUFEN'
      EXPORTING
        I_AUGBL                 = LS_DISP-AUGBL
        I_BUKRS                 = PA_BUKRS
        I_GJAHR                 = LS_DISP-BUDAT+0(4)
        I_STGRD                 = '03'
*       I_NO_AUTH               = ' '
     EXCEPTIONS
       NOT_POSSIBLE_FBRA       = 1
       NOT_POSSIBLE_FB08       = 2
       OTHERS                  = 3
              .
    IF SY-SUBRC <> 0.
* Implement suitable error handling here
    ENDIF.


    IF SY-MSGID = 'F5' AND SY-MSGTY = 'S' AND SY-MSGNO = '312'.
*A.	전표 처리 결과, 성공
      UPDATE zcfbt2012 SET augbl = ''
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
      ls_disp-augbl   = space.
      ls_disp-status  = icon_erase.
      MESSAGE s072 WITH SY-MSGV1 INTO ls_disp-message.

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
*& Form make_document_AUTO
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM make_document_auto USING ps_disp TYPE ts_item
                              pv_inx
                        CHANGING pv_belnr.


**“BKPF
  APPEND VALUE #( tcode = 'FB01'
                  bukrs = pa_bukrs
                  blart = 'T2'
                  waers = gs_t001-waers
                  bktxt = '출금' && ps_disp-zfb_pay_zuonr
                  budat = ps_disp-tran_date
                  bldat = ps_disp-tran_date )  TO gt_bbkpf.
*
*“LINE : 출금
  APPEND VALUE #( newbs = '50'
                  newko = gs_bank-hkont
                  wrbtr = ZCL_CA_GRID_TOOL=>conv_cur_amt_to_extr( ps_disp-outamt )
                  sgtxt = '집금' && ps_disp-zfb_pay_zuonr
                  valut = ps_disp-tran_date )  TO gt_bbseg.
*“LINE : 출금가계정
  APPEND VALUE #( newbs = '40'
                  newko = gs_bank-zhkont_out
                  wrbtr = ZCL_CA_GRID_TOOL=>conv_cur_amt_to_extr( ps_disp-outamt )
                  sgtxt = '출금' && ps_disp-zfb_pay_zuonr
                  zuonr = ps_disp-zfb_pay_zuonr )  TO gt_bbseg.

*ZFI_DOC_POSTING
  call function 'ZCFI_DOCUMENT_POSTING'
    EXPORTING
      iv_post_type = 'C'
      iv_bdc_mode  = p_bdcmd
    TABLES
      it_bbkpf     = gt_bbkpf
      it_bbseg     = gt_bbseg
      et_msg       = gt_msg.

  READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
  IF sy-subrc = 0.  "전표생성
*   전표가 성공인 경우,
    ps_disp-vblnr = pv_belnr = ls_msg-msgv1.
    PERFORM make_message USING ls_msg CHANGING ps_disp-message.
*
*  zcfbt2012 테이블에서 해당하는 아래의 필드 값에 대해 update(modify) 처리 한다.
    UPDATE zcfbt2012 SET vblnr = ps_disp-vblnr
                        aedat = sy-datum
                        aezet = sy-uzeit
                        aenam = sy-uname
                  WHERE tran_date     = ps_disp-tran_date
                    AND tran_cnt      = ps_disp-tran_cnt
                    AND tran_seq      = ps_disp-tran_seq
                    AND bukrs         = pa_bukrs
                    AND gjahr         = ps_disp-tran_date+0(4)
                    AND zfb_pay_zuonr = ps_disp-zfb_pay_zuonr.
    COMMIT WORK.

  ELSE.
*      전표가 실패인 경우, 전표 처리 결과 메시지 구성
    READ TABLE gt_msg INTO ls_msg WITH KEY msgty = 'E'.
    IF sy-subrc = 0.
      PERFORM make_message USING ls_msg CHANGING ps_disp-message.
    ENDIF.

  ENDIF.

  MODIFY gt_data_auto FROM ps_disp INDEX pv_inx.
  CLEAR : gt_bbkpf, gt_bbkpf[], gt_bbseg, gt_bbseg[], gt_msg, gt_msg[].

ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_fb05_document_AUTO
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM make_fb05_document_auto USING ps_disp TYPE ts_item
                                   pv_inx
                             CHANGING pv_augbl.

  DATA lv_bukrs       TYPE bukrs.
  DATA lv_belnr       TYPE belnr_d.
  DATA lv_gjahr       TYPE gjahr.

*A.	반제처리 시, BUKRS / ZFB_PAY_ZUONR 의 값을 기준으로 BSIS에서 출금가계정에 대한 미결내역,
* BSIK 에서 채무에 대한 미결항목을 추출하여 구성한다.

*“BKPF
  APPEND VALUE #( tcode = 'FB05'
                  bukrs = pa_bukrs
                  blart = 'ZP'
                  waers = gs_t001-waers
                  auglv = 'UMBUCHNG'
                  bktxt = '출금반제' && ps_disp-zfb_pay_zuonr
                  budat = ps_disp-tran_date
                  bldat = ps_disp-tran_date )  TO gt_bbkpf.

*“BSELK : 출금가계정 선택
*계정유형 : S
*계정 : GS_BANK-ZHKONT_OUT.
  APPEND VALUE #( agbuk = pa_bukrs
                  agkon = gs_bank-zhkont_out
                  agkoa = zfb01_s )  TO gt_bselk.

*“BSELP 출금가계정(1건)
*BELNR = GS_MAIN-(ZFB_PAY_)ZUONR+1(17)
*미결항목을 가져올 때는 BSIS 에서
*BUKRS /ZUONR 조건으로 해당하는 항목을 추출하여 구성함
  DATA  : lv_belnrp TYPE belnr_d,
          lv_gjahrp TYPE gjahr,
          lv_buzeip TYPE buzei.

  SELECT SINGLE belnr gjahr buzei
    FROM bsis
    INTO ( lv_belnrp, lv_gjahrp, lv_buzeip )
   WHERE bukrs = pa_bukrs
     AND zuonr = ps_disp-zfb_pay_zuonr+1(17).
  IF sy-subrc = 0.
    APPEND VALUE #( stype = 'S'
                    feldn_1 = 'BELNR'
                    slvon_1 = lv_belnrp && lv_gjahrp && lv_buzeip ) TO gt_bselp.
  ENDIF.


*“BSELK : AP 선택
*계정유형 : K
*계정 : GS_MAIN-LIFNR
  APPEND VALUE #( stype = 'K'
                  agbuk = pa_bukrs
                  agkon = ps_disp-lifnr
                  agkoa = zfb01_k
                  xnops = abap_true )  TO gt_bselk.

  SELECT belnr, gjahr, buzei
    FROM bsik
    INTO TABLE @DATA(lt_bsik)
   WHERE bukrs = @pa_bukrs
     AND gjahr = @ps_disp-zfb_pay_zuonr+11(4)
     AND belnr = @ps_disp-zfb_pay_zuonr+1(10)
     AND buzei = @ps_disp-zfb_pay_zuonr+15(3).
  IF sy-subrc = 0.
    DATA ls_bselp  TYPE bselp.
    LOOP AT  lt_bsik INTO DATA(ls_bsik).
      ls_bselp-stype   = 'K'.
      ls_bselp-feldn_1 = 'BELNR'.
      ls_bselp-slvon_1 = ls_bsik-belnr && ls_bsik-gjahr && ls_bsik-buzei .
      APPEND ls_bselp TO gt_bselp.
    ENDLOOP.
  ENDIF.

*“BSELP  AP항목 : N건
*BELNR = GS_MAIN-(ZFB_PAY_)ZUONR+1(17)
*미결항목을 가져올 때는 BSIK 에서
*BUKRS /ZUONR 조건으로 해당하는 항목을 추출하여 구성함
  CLEAR : lt_bsik[].
  SELECT belnr, gjahr, buzei
    FROM bsik
    INTO TABLE @lt_bsik
   WHERE bukrs = @pa_bukrs
     AND rebzj = @ps_disp-zfb_pay_zuonr+11(4)
     AND rebzg = @ps_disp-zfb_pay_zuonr+1(10)
     AND rebzz = @ps_disp-zfb_pay_zuonr+15(3).
  IF sy-subrc = 0.
    LOOP AT lt_bsik INTO ls_bsik.
      ls_bselp-stype   = 'K'.
      ls_bselp-feldn_1 = 'BELNR'.
      ls_bselp-slvon_1 = ls_bsik-belnr && ls_bsik-gjahr && ls_bsik-buzei .
      APPEND ls_bselp TO gt_bselp.
    ENDLOOP.

  ENDIF.

*ZFI_DOC_POSTING
  CLEAR : lv_bukrs, lv_belnr, lv_gjahr.
  call function 'ZFI_DOC_POSTING'
    EXPORTING
      iv_post_type = 'C'
      iv_bdc_mode  = p_bdcmd
*     IV_MULTI_BSELK       = 'X'
*     IV_MULTI_BWITH       = ' '
*     IV_SIMULATION        = ' '
*     IV_MSG_POPUP = ' '
    IMPORTING
      ev_bukrs     = lv_bukrs
      ev_belnr     = lv_belnr
      ev_gjahr     = lv_gjahr
    TABLES
      it_bbkpf     = gt_bbkpf
      it_bbseg     = gt_bbseg
      it_bselk     = gt_bselk
      it_bselp     = gt_bselp
      et_msg       = gt_msg.

*4.	성공, 실패 유뮤에 따라 zcfbt2012 테이블 업데이트
*A.	전표 처리 결과, 성공
  READ TABLE gt_msg INTO DATA(ls_msg) WITH KEY msgid = 'F5' msgty = 'S' msgno = '312'.
  IF sy-subrc = 0.  "전표생성

*i.	테이블 업데이트 처리
*1.	AUGBL  = (반제전표번호)
*2.	AEDAT = (시스템일자)
*3.	AEZET = (시스템시간)
*4.	AENAM = (사용자ID)
*ii.  GT_MAIN 업데이트 처리
*2.	메시지 = (전표처리 성공 메시지 )
    UPDATE zcfbt2012 SET augbl = lv_belnr
                        aedat = sy-datum
                        aezet = sy-uzeit
                        aenam = sy-uname
                  WHERE tran_date     = ps_disp-tran_date
                    AND tran_cnt      = ps_disp-tran_cnt
                    AND tran_seq      = ps_disp-tran_seq
                    AND bukrs         = pa_bukrs
                    AND gjahr         = ps_disp-tran_date(4)
                    AND zfb_pay_zuonr = ps_disp-zfb_pay_zuonr.
    COMMIT WORK.

    PERFORM make_message USING ls_msg CHANGING ps_disp-message.

    ps_disp-augbl = pv_augbl = lv_belnr.

  ELSE.

*B.	위 성공메세지가 아닌경우, 메시지 처리 결과 중 ‘E’인 값을 읽음
*상태 = ICON_STATUS_CRITICAL
*i.	메시지 = (전표변경 실패 메시지)
    READ TABLE gt_msg INTO ls_msg WITH KEY msgty = 'E'.
    IF sy-subrc = 0.
      PERFORM make_message USING ls_msg CHANGING ps_disp-message.
    ENDIF.

  ENDIF.

  MODIFY gt_data_auto FROM ps_disp INDEX pv_inx.
  CLEAR : gt_bbkpf, gt_bbkpf[], gt_bbseg, gt_bbseg[].
  CLEAR : gt_bselk, gt_bselk[], gt_bselp, gt_bselp[], gt_msg, gt_msg[].
  CLEAR : lv_bukrs, lv_belnr, lv_gjahr.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form make_auto_document
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM make_auto_document .

  DATA lv_belnr TYPE belnr_d.
  DATA lv_augbl TYPE belnr_d.
  DATA lv_scnt  TYPE i.
  DATA lv_ecnt  TYPE i.

  LOOP AT gt_data_auto INTO gs_data_auto.
    CLEAR : lv_belnr, lv_augbl.
    DATA(lv_inx) = sy-tabix.
    PERFORM make_document_auto USING gs_data_auto lv_inx
                               CHANGING lv_belnr.        "출금전표 생성
    CHECK lv_belnr IS NOT INITIAL.
    PERFORM make_fb05_document_auto USING gs_data_auto lv_inx
                                    CHANGING lv_augbl.   "반제전표 생성

    IF lv_belnr IS NOT INITIAL AND lv_augbl IS NOT INITIAL.
      lv_scnt += 1.
    ENDIF.
  ENDLOOP.

*최종 처리 결과를 아래와 같이 메시지 처리 한다.
*A.	메시지 타입 : 성공
*B.	메시지 : 펌뱅킹 원화이체 자동 전표 처리 결과(총: X건, 성공: X건, 실패: X건)
  DATA(lv_tcnt) = lines( gt_data_auto ).
  lv_ecnt = lv_tcnt - lv_scnt.

  MESSAGE s007 WITH  lv_tcnt lv_scnt lv_ecnt.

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

*. 출금 계좌 정보 추출
  "펌뱅킹 원화 출금계좌는 1개만 설정 가능함
  CLEAR gs_bank.

  SELECT SINGLE *
    INTO CORRESPONDING FIELDS OF gs_bank
    FROM zCfbt0010
   WHERE bukrs = pa_bukrs
     AND banks = gs_t001-land1
     AND zfb_set_outdt = 'O1'.
  IF sy-subrc <> 0.
    MESSAGE s001 DISPLAY LIKE zfb01_e WITH TEXT-m10.
    "펌뱅킹 원화 출금계좌가 지정되지 않았습니다(ZFBC0010 펌뱅킹 출금계좌 등록 필요)
    LEAVE LIST-PROCESSING.
  ENDIF.


*. 이체차수 추출
  CLEAR gv_trcnt.
  SELECT SINGLE MAX( tran_cnt )
    FROM zcfbt2010
    INTO @gv_trcnt
   WHERE tran_date = @pa_date.

  gv_trcnt += 1.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_rb_tra_individual
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_rb_tra_individual .


*. AP 지급대상 추출 : zCfbt1110 / BSIK  추출( 펌뱅킹 전송이력은 제외 )
  SELECT a~*, c~name1
    FROM zCfbt1110 AS a INNER JOIN BSIK AS B "bsik_view AS b
                               ON a~bukrs = b~bukrs
                              AND a~zuonr = b~zuonr
                              AND a~belnr = b~belnr
                              AND a~gjahr = b~gjahr
                              AND a~buzei = b~buzei
                       INNER JOIN lfa1 AS c
                               ON a~lifnr = c~lifnr
   WHERE NOT EXISTS ( SELECT *
                        FROM zcfbt2010
                       WHERE bukrs = a~bukrs
                         AND zfb_pay_zuonr = a~zuonr
                         AND NOT ( zfb_pay_stat = 'R' OR
                                   zfb_pay_stat = 'D' ) )
*     AND EXISTS ( SELECT *
*                    FROM zCfbt1112
*                   WHERE bukrs = a~bukrs
*                     AND belnr = a~belnr
*                     AND gjahr = a~gjahr
*                     AND buzei = a~buzei
*                     AND gw_doc_no IS NOT INITIAL )
     AND a~bukrs = @pa_bukrs
     AND a~kidno = @pa_date
     AND a~zlsch IN @gr_inv
     AND a~bschl = '31'
*     ORDER BY a~gjahr, a~zuonr, a~belnr, a~buzei
    ORDER BY a~zlsch, a~lifnr, a~zuonr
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
                       INNER JOIN lfa1 AS c
                               ON a~lifnr = c~lifnr
   WHERE NOT EXISTS ( SELECT *
                        FROM zcfbt2010
                       WHERE bukrs = a~bukrs
                         AND zfb_pay_zuonr = a~zuonr
                         AND NOT ( zfb_pay_stat = 'R' OR
                                   zfb_pay_stat = 'D' ) )
*     AND EXISTS ( SELECT *
*                    FROM zCfbt1112
*                   WHERE bukrs = a~bukrs
*                     AND belnr = a~belnr
*                     AND gjahr = a~gjahr
*                     AND buzei = a~buzei
*                     AND gw_doc_no IS NOT INITIAL )
     AND a~bukrs EQ @pa_bukrs
     AND a~kidno EQ @pa_date
     AND a~zlsch IN @gr_inv
     AND a~shkzg EQ @zfb01_s
     AND a~rebzg IS NOT INITIAL
    ORDER BY a~gjahr, a~zuonr, a~belnr, a~buzei
    INTO CORRESPONDING FIELDS OF TABLE @gt_cm.



*2-4. GT_AP 를 LOOP 하면서 ALV 조회에 대한 GT_MAIN 데이터를 구성한다.
  DATA lv_cnt TYPE i.  "카운트 처리 변수
  DATA lv_tbx TYPE i.

  LOOP AT gt_ap INTO DATA(ls_ap).
    MOVE-CORRESPONDING ls_ap TO gs_disp.

    gs_disp-status    = icon_led_inactive.
*    gs_disp-zfb_pay_stat = TEXT-024.  "미전송

    gs_disp-tran_date     = ls_ap-kidno.
    gs_disp-tran_cnt      = gv_trcnt.
    lv_tbx                += 1.
    gs_disp-tran_seq      = lv_tbx.   "지급 일련번호(0001-9999)
    gs_disp-zfb_pay_zuonr = ls_ap-zuonr.
    gs_disp-outbankcd     = gs_bank-bankl.
    gs_disp-outacctno     = gs_bank-zfb_bankn.
    gs_disp-inbankcd      = ls_ap-bankl.      "입금은행
    gs_disp-inacctno      = ls_ap-zfb_bankn.
*
*“출금금액의 경우, GS_AP-WRBTR 금액에서 GT_CM에서 송장참조번호 기준으로 금액을 차감처리해준다. 이때, ‘송장참조 여부’ 필드에 카운트 처리할 값을 같이 지정한다.
    gs_disp-outamt = ls_ap-wrbtr.
    LOOP AT gt_cm INTO DATA(ls_cm) WHERE rebzgc = ls_ap-belnr
                                     AND rebzjc = ls_ap-gjahr
                                     AND rebzzc = ls_ap-buzei.

      "출금액 계산
**      gs_disp-outamt = ls_cm-wrbtr + gs_disp-outamt.
      gs_disp-outamt = gs_disp-outamt - ls_cm-wrbtr.
      lv_cnt += 1.

      "Insert 처리를 위한 데이터 가공
      ls_cm-tran_date     = gs_disp-tran_date.
      ls_cm-tran_cnt      = gs_disp-tran_cnt.
      ls_cm-tran_seq      = gs_disp-tran_seq.
      ls_cm-zfb_pay_zuonr = gs_disp-zfb_pay_zuonr.
      MODIFY gt_cm FROM ls_cm.
    ENDLOOP.

    gs_disp-cm_cnt = COND #( WHEN lv_cnt IS NOT INITIAL THEN |{ '총' }{ lv_cnt + 1 }{ '건' }|  ELSE '' ).
    APPEND gs_disp TO gt_disp. CLEAR : gs_disp, lv_cnt.

  ENDLOOP.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_rb_tra_collect
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_rb_tra_collect .

*.
  DATA: ls_col TYPE ts_col.


*. AP 지급대상 추출 : zCfbt1110 / BSIK  추출( 펌뱅킹 전송이력은 제외 )
  SELECT a~*, c~name1
    FROM zCfbt1110 AS a INNER JOIN bsik_view AS b
                               ON a~bukrs = b~bukrs
                              AND a~zuonr = b~zuonr
                              AND a~belnr = b~belnr
                              AND a~gjahr = b~gjahr
                              AND a~buzei = b~buzei
                       INNER JOIN lfa1 AS c
                               ON a~lifnr = c~lifnr
   WHERE NOT EXISTS ( SELECT *
                        FROM zcfbt2010
                       WHERE bukrs = a~bukrs
                         AND zfb_pay_zuonr = a~zuonr
                         AND NOT ( zfb_pay_stat = 'R' OR
                                   zfb_pay_stat = 'D' ) )
*     AND EXISTS ( SELECT *
*                    FROM zCfbt1112
*                   WHERE bukrs = a~bukrs
*                     AND belnr = a~belnr
*                     AND gjahr = a~gjahr
*                     AND buzei = a~buzei
*                     AND gw_doc_no IS NOT INITIAL )
     AND a~bukrs EQ @pa_bukrs
     AND a~kidno EQ @pa_date
     AND a~waers EQ @gs_t001-waers
     AND a~zlsch IN @gr_col   "지급방법: F.
    INTO CORRESPONDING FIELDS OF TABLE @gt_em.

  SORT gt_em BY zuonr
                wrbtr DESCENDING
                belnr.


*. Collect 처리
  CHECK gt_em IS NOT INITIAL.
  LOOP AT gt_em INTO DATA(ls_em).
    CLEAR ls_col.

    ls_col-tran_date     = ls_em-kidno.      "지급요청일자
    ls_col-zfb_pay_zuonr = ls_em-zuonr.      "지급Key
    ls_col-waers         = ls_em-waers.      "통화키
    ls_col-outdesc       = ls_em-zuonr.      "출금적요
    ls_col-inbankcd      = ls_em-bankl.      "입금은행
    ls_col-inacctno      = ls_em-zfb_bankn.  "입금계좌
    ls_col-indesc        = gs_t001-butxt.    "입금적요
    ls_col-depositor     = ls_em-depositor.  "예금주명

    ls_col-tot_cnt       = 1.                "count 합산 처리
*    ls_col-sum_wrbtr     = ls_em-wrbtr.      "전표금액 합산 처리
    IF ls_em-shkzg = zfb01_s.
      ls_col-sum_wrbtr   = ls_em-wrbtr * -1.
    ELSE.
      ls_col-sum_wrbtr   = ls_em-wrbtr.
    ENDIF.

    COLLECT ls_col INTO gt_col.
  ENDLOOP.


*. gt_disp 추가
  DATA: lv_tbx TYPE i.

  LOOP AT gt_col INTO ls_col.
    CLEAR gs_disp.
    MOVE-CORRESPONDING ls_col TO gs_disp.

    "지급일련번호 추출
    IF sy-tabix = 1.
      lv_tbx = lines( gt_disp ).
    ENDIF.

    "Detail 데이터 구성
    CLEAR ls_em.
    READ TABLE gt_em INTO ls_em WITH KEY zuonr = ls_col-zfb_pay_zuonr.
    IF sy-subrc = 0.
      MOVE-CORRESPONDING ls_em TO gs_disp.
    ENDIF.

    "Collect 데이터 구성
    gs_disp-status    = icon_led_inactive.
*    gs_disp-zfb_pay_stat = TEXT-024.  "미전송

    gs_disp-tran_date     = ls_col-tran_date.      "지급요청일자
    gs_disp-tran_cnt      = gv_trcnt.              "지급차수
    lv_tbx                += 1.
    gs_disp-tran_seq      = lv_tbx.                "지급 일련번호(0001-9999)
    gs_disp-zfb_pay_zuonr = ls_col-zfb_pay_zuonr.  "펌뱅킹 지급 KEY
    gs_disp-outbankcd     = gs_bank-bankl.         "출금은행
    gs_disp-outacctno     = gs_bank-zfb_bankn.     "출금계좌
    gs_disp-outamt        = ls_col-sum_wrbtr.
    gs_disp-cm_cnt        = COND #( WHEN ls_col-tot_cnt IS NOT INITIAL THEN |{ '총' }{ ls_col-tot_cnt }{ '건' }|  ELSE '' ).

    APPEND gs_disp TO gt_disp.

  ENDLOOP.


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
  PERFORM get_rb_tra_individual.  "개별지급 대상 추출(지급방법 B,D,E )
**  PERFORM get_rb_tra_collect.     "합산지급 대상 추출(지급방법 F   )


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

  CASE p_auto.
    WHEN abap_false.   "자동전표 처리 FALSE
      PERFORM get_rb_dis_manual.

    WHEN abap_true.    "자동전표 처리 TRUE
      PERFORM get_rb_dis_auto.

    WHEN OTHERS.
  ENDCASE.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_rb_dis_manual
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_rb_dis_manual .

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
         CAST( a~outamt AS CURR( 23, 2 ) ) AS outamt,
         a~outdesc,
         a~inbankcd,
         a~inacctno,
         a~indesc,
         a~inownernm AS depositor,
         a~send_date,
         a~send_time,
         c~vblnr,
         c~augbl
  FROM zcfbt2010 AS a INNER JOIN zcfbt2012 AS c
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
    FROM zcfbt2011 AS d INNER JOIN @lt_disp AS h
                                    ON d~tran_date     = h~tran_date
                                   AND d~tran_cnt      = h~tran_cnt
                                   AND d~tran_seq      = h~tran_seq
                                   AND d~bukrs         = h~bukrs
                                   AND d~zfb_pay_zuonr = h~zfb_pay_zuonr
                       INNER JOIN lfa1 AS m
                                    ON d~lifnr         = m~lifnr
    INTO CORRESPONDING FIELDS OF TABLE @gt_2011.

  SORT gt_2011 BY zfb_pay_zuonr
                  wrbtr DESCENDING
                  belnr.


*.
  LOOP AT lt_disp INTO DATA(ls_data).
    MOVE-CORRESPONDING ls_data TO gs_disp.

    gs_disp-status = COND #( WHEN gs_disp-zfb_pay_stat = 'X' THEN icon_transfer
                             WHEN gs_disp-zfb_pay_stat = 'T' THEN icon_failure
                             WHEN gs_disp-zfb_pay_stat = 'V' THEN icon_led_yellow
                             WHEN gs_disp-zfb_pay_stat = 'O' THEN
                               COND #( WHEN gs_disp-vblnr IS NOT INITIAL AND gs_disp-augbl IS NOT INITIAL THEN icon_complete
                                                                                                          ELSE icon_led_green )
                             WHEN gs_disp-zfb_pay_stat = 'R' THEN icon_led_red
                             WHEN gs_disp-zfb_pay_stat = 'D' THEN icon_no_status
                                                             ELSE ''   ).

    "출금정보
    gs_disp-waers     = gs_t001-waers.
    CALL FUNCTION 'CURRENCY_AMOUNT_IDOC_TO_SAP'
      EXPORTING
        currency    = gs_t001-waers
        idoc_amount = gs_disp-outamt
      IMPORTING
        sap_amount  = gs_disp-outamt.

    "Detail 정보
    CLEAR lv_cnt.
    LOOP AT gt_2011 INTO DATA(ls_2011)
      WHERE zfb_pay_zuonr = ls_data-zfb_pay_zuonr.

      "합산 건수 카운팅
      lv_cnt   += 1.

      "지급정보 Detail 지정
      IF lv_cnt = 1.
        MOVE-CORRESPONDING ls_2011 TO gs_disp.
      ENDIF.
    ENDLOOP.

    gs_disp-cm_cnt = COND #( WHEN lv_cnt > 1 THEN |{ '총' }{ lv_cnt }{ '건' }|  ELSE '' ).

    APPEND gs_disp TO gt_disp.    CLEAR : gs_disp.

  ENDLOOP.

*.
  SORT gt_disp BY tran_date
                  tran_cnt
                  tran_seq.



ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_rb_dis_auto
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM get_rb_dis_auto .

*-------------------------------------------------------------------*
*. cf)
* 내부통제팀 요청으로, 권한이 있는 자금팀 관리자가
* 펌뱅킹 이체이력을 확인 후, 전표처리 할 수 있도록 업무 협의[ 2025.06.05 ]
*    p_auto 파라미터 옵션 no-display 로 변경함
*-------------------------------------------------------------------*


**  SELECT b~tran_date, b~tran_cnt, b~tran_seq, b~bukrs, b~zfb_pay_zuonr, b~belnr,
**         b~gjahr, b~buzei, b~lifnr, b~budat, b~waers, b~blart, b~bschl, b~shkzg,
**         b~dmbtr, b~wrbtr AS outamt, b~sgtxt, b~hkont, b~zterm, b~netdt, b~zlsch, b~zlspr,
**         b~bvtyp, b~rebzg, b~rebzj, b~rebzz, b~xref3, b~banks, b~bankl, b~bankn,
**         b~bkref, b~zfb_bankn, b~koinh, b~depositor, b~kidno, e~name1, c~vblnr, c~augbl
**    FROM zcfbt2010 AS a INNER JOIN zcfbt2011 AS b
**                               ON a~bukrs = b~bukrs
**                              AND a~zfb_pay_zuonr = b~zfb_pay_zuonr
**                       INNER JOIN zcfbt2012 AS c
**                               ON a~tran_date = c~tran_date
**                              AND a~tran_cnt = c~tran_cnt
**                              AND a~tran_seq = c~tran_seq
**                              AND a~bukrs = c~bukrs
**                              AND a~zfb_pay_zuonr = c~zfb_pay_zuonr
**                       INNER JOIN bseg AS d
**                               ON b~bukrs = d~bukrs
**                              AND b~belnr = d~belnr
**                              AND b~gjahr = d~gjahr
**                              AND b~buzei = d~buzei
**                       INNER JOIN lfa1 AS e
**                              ON b~lifnr = e~lifnr
**   WHERE a~bukrs EQ @pa_bukrs
**     AND a~tran_date EQ @pa_date
**     AND a~tran_cnt  IN @so_cnt
**     AND a~zfb_pay_stat EQ @zfb01_o
**     AND c~vblnr IS INITIAL
**     AND c~augbl IS INITIAL
**    INTO TABLE @DATA(lt_disp_auto).
**
**  gt_data_auto  = CORRESPONDING #( lt_disp_auto ).
**
**  IF gt_data_auto[] IS INITIAL.
**    MESSAGE s003 DISPLAY LIKE zfb01_e.
**    EXIT.
**  ENDIF.
**
**  PERFORM lock_program.
**
**  CHECK gv_exit IS INITIAL.
**
***추출된 값을 LOOP 돌면서 아래의 2개 버튼 처리 로직을 수행하고, 성공, 실패에 대한 카운팅 처리를 수행한다.
***A.	‘출금전표 생성’
***B.	( 출금전표 생성이 정상적으로 성공된 경우)  ‘반제전표 생성’
***C.	출금전표 생성과 반제전표 생성이 모두 정상적으로 성공된 경우 성공으로 카운팅 처리
***둘 중 한 건이라도 오류가 발생한 경우 실패로 카운팅 처리
**  PERFORM make_auto_document.
**  PERFORM umlock_program.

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
*& Form set_plan_screen
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
FORM set_plan_screen .

*.
  DATA lt_fields TYPE STANDARD TABLE OF sval.

*.
  CLEAR: gv_datum, gv_uzeit, gv_datetime.

*.
  APPEND VALUE #( tabname = 'BKPF' fieldname = 'CPUDT' fieldtext = '예약일자' ) TO lt_fields.
  APPEND VALUE #( tabname = 'BKPF' fieldname = 'CPUTM' fieldtext = '에약시간'
                  value   = '160000' ) TO lt_fields.

*.
  CALL FUNCTION 'POPUP_GET_VALUES'
    EXPORTING
      popup_title     = '[FB] 예약이체'
    TABLES
      fields          = lt_fields
    EXCEPTIONS
      error_in_fields = 1
      OTHERS          = 2.

  IF lt_fields IS NOT INITIAL.
    DATA(lv_datum) = lt_fields[ 1 ]-value.
    DATA(lv_uzeit) = lt_fields[ 2 ]-value.

    IF    lv_datum < sy-datum.
      MESSAGE i000 WITH TEXT-m11.    "예약일자는 과거를 지정할 수 없습니다.
      gv_exit = zfb01_error.
      EXIT.

    ELSEIF lv_datum = sy-datum.
      IF  lv_uzeit < sy-uzeit.
        MESSAGE i000 WITH TEXT-m12.  "예약일시는 과거를 지정할 수 없습니다.
        gv_exit = zfb01_error.
        EXIT.

      ELSE.
        gv_datum = lv_datum.
        gv_uzeit = lv_uzeit.

      ENDIF.

    ELSE.
      gv_datum = lv_datum.
      gv_uzeit = lv_uzeit.

    ENDIF.
  ENDIF.

*.
  IF gv_datum IS INITIAL OR gv_uzeit IS INITIAL.
    MESSAGE i000 WITH TEXT-m13.  "예약일시가 지정되지 않았습니다.
    gv_exit = zfb01_error.

  ELSE.
    "예약이체 실행일시(YYYY-MM-DD HH:MM:SS)
    gv_datetime = |{ gv_datum+0(4) && '-' &&
                     gv_datum+4(2) && '-' &&
                     gv_datum+6(2) } {
                     gv_uzeit+0(2) && ':' &&
                     gv_uzeit+2(2) && ':' &&
                     gv_uzeit+4(2) }|.

  ENDIF.


ENDFORM.
*&---------------------------------------------------------------------*
*& Form append_table_plan
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> LT_INDEX
*&---------------------------------------------------------------------*
FORM append_table_resv USING  pt_rows TYPE lvc_t_row.

*.
  DATA: lt_ap TYPE tt_ap,
        ls_ap TYPE ts_ap.
  DATA: lt_cm TYPE tt_cm,
        ls_cm TYPE ts_cm.
  DATA: lt_em TYPE tt_em,
        ls_em TYPE ts_em.
  DATA: ls_data TYPE ts_disp.


*-- 1) zcfbt2010  [FB] 원화지급이체 FirmBanking Header : Insert
  TRY.
      INSERT zcfbt2010 FROM TABLE @( VALUE #( FOR _s_data IN gt_data
                                            ( VALUE #( BASE CORRESPONDING #( _s_data )
                                                       bukrs = pa_bukrs
                                                       gjahr = _s_data-tran_date+0(4)
                                                       zfb_pay_stat = 'X'
*                                                       resv_datetime = gv_datetime
                                                       outamt = _s_data-outamt * 100
                                                       outdesc = _s_data-zfb_pay_zuonr
                                                       indesc = gs_t001-butxt(20)
                                                       inownernm = _s_data-depositor
                                                       memo = _s_data-tran_cnt && _s_data-tran_seq && '_' && _s_data-sgtxt
                                                       tran_key = 'PAYMENT_BC_' &&
                                                                  _s_data-tran_date && _s_data-tran_cnt && _s_data-tran_seq
                                                       erdat = sy-datum
                                                       erzet = sy-uzeit
                                                       ernam = sy-uname ) ) ) ).
    CATCH cx_root.
      ROLLBACK WORK.
      MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m01. "이체 내역 전송에 실패했습니다.
      EXIT.
  ENDTRY.


*-- 2) zcfbt2011  [FB] 원화지급이체 FirmBanking Detail  : Insert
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
      INSERT zcfbt2011 FROM TABLE @( VALUE #( FOR _s_ap IN lt_ap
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
      INSERT zcfbt2011 FROM TABLE @( VALUE #( FOR _s_cm IN lt_cm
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


*     2.3> GT_EM : 합산지급대상 미결항목(임직원지급)
  TRY.
      "선택된 이체대상의 임직원 미결항목 지정
      CLEAR: ls_data, ls_em, lt_em.
      LOOP AT gt_data INTO ls_data.
        LOOP AT gt_em INTO ls_em WHERE zuonr = ls_data-zfb_pay_zuonr.
          ls_em-tran_date     = ls_data-tran_date.
          ls_em-tran_cnt      = ls_data-tran_cnt.
          ls_em-tran_seq      = ls_data-tran_seq.
          ls_em-zfb_pay_zuonr = ls_data-zfb_pay_zuonr.

          APPEND ls_em TO lt_em.
        ENDLOOP.
      ENDLOOP.

      "Insert
      INSERT zcfbt2011 FROM TABLE @( VALUE #( FOR _s_em IN lt_em
                                            ( VALUE #( BASE CORRESPONDING #( _s_em )
                                                       bukrs = pa_bukrs
                                                       erdat = sy-datum
                                                       erzet = sy-uzeit
                                                       ernam = sy-uname ) ) ) ).
    CATCH cx_root.
      ROLLBACK WORK.
      MESSAGE s000 DISPLAY LIKE zfb01_error WITH TEXT-m01. "Data insert error.
      EXIT.
  ENDTRY.


*-- 3)  zcfbt2012 zcfbt2010 테이블에 저장되는 키값 기준으로 동일하게 데이터를 구성.
*( 전표이력 관리를 위한 테이블임 )
  TRY.
      INSERT zcfbt2012 FROM TABLE @( VALUE #( FOR _s_data IN gt_data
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
*메시지 : 총 x건의 예약이체 전송이 완료되었습니다.
  DATA(lv_cnt) = lines( gt_data ).
  MESSAGE s032 WITH lv_cnt.


*.  ALV REFRESH 처리
  grf_grid->get_grid( )->refresh_table_display( ).

ENDFORM.
