TYPE-POOL zfb01 .

CONSTANTS:
  ZFB01_ERROR    type sy-msgty   VALUE 'E',
  ZFB01_WARNING  type sy-msgty   VALUE 'W' ,
  ZFB01_info     type sy-msgty   VALUE 'I' ,
  ZFB01_SUCCESS  type sy-msgty   VALUE 'S'.

CONSTANTS : ZFB01_KRW TYPE WAERS VALUE 'KRW',
            ZFB01_USD TYPE WAERS VALUE 'USD'.



CONSTANTS :  zfb01_eq TYPE CHAR02 VALUE 'EQ' ,
             zfb01_NE TYPE CHAR02 VALUE 'NE' .



CONSTANTS : ZFB01_0 TYPE CHAR01 VALUE '0',
            ZFB01_1 TYPE CHAR01 VALUE '1',
            ZFB01_2 TYPE CHAR01 VALUE '2',
            ZFB01_3 TYPE CHAR01 VALUE '3',
            ZFB01_4 TYPE CHAR01 VALUE '4',
            ZFB01_5 TYPE CHAR01 VALUE '5',
            ZFB01_6 TYPE CHAR01 VALUE '6',
            ZFB01_7 TYPE CHAR01 VALUE '7',
            ZFB01_8 TYPE CHAR01 VALUE '8',
            ZFB01_9 TYPE CHAR01 VALUE '9',
            ZFB01_A TYPE CHAR01 VALUE 'A',
            ZFB01_B TYPE CHAR01 VALUE 'B',
            ZFB01_C TYPE CHAR01 VALUE 'C',
            ZFB01_D TYPE CHAR01 VALUE 'D',
            ZFB01_E TYPE CHAR01 VALUE 'E',
            ZFB01_F TYPE CHAR01 VALUE 'F',
            ZFB01_G TYPE CHAR01 VALUE 'G',
            ZFB01_H TYPE CHAR01 VALUE 'H',
            ZFB01_I TYPE CHAR01 VALUE 'I',
            ZFB01_J TYPE CHAR01 VALUE 'J',
            ZFB01_K TYPE CHAR01 VALUE 'K',
            ZFB01_L TYPE CHAR01 VALUE 'L',
            ZFB01_M TYPE CHAR01 VALUE 'M',
            ZFB01_N TYPE CHAR01 VALUE 'N',
            ZFB01_O TYPE CHAR01 VALUE 'O',
            ZFB01_P TYPE CHAR01 VALUE 'P',
            ZFB01_Q TYPE CHAR01 VALUE 'Q',
            ZFB01_R TYPE CHAR01 VALUE 'R',
            ZFB01_S TYPE CHAR01 VALUE 'S',
            ZFB01_T TYPE CHAR01 VALUE 'T',
            ZFB01_U TYPE CHAR01 VALUE 'U',
            ZFB01_V TYPE CHAR01 VALUE 'V',
            ZFB01_W TYPE CHAR01 VALUE 'W',
            ZFB01_X TYPE CHAR01 VALUE 'X',
            ZFB01_Y TYPE CHAR01 VALUE 'Y',
            ZFB01_Z TYPE CHAR01 VALUE 'Z'.

CONSTANTS :  ZFB01_save    type  sy-ucomm value 'SAVE'  ,
             zfb01_new     type  char01 value 'N'  ,
             zfb01_CHANGE  type  char01 value 'C'  .


CONSTANTS :  zfb01_end_date TYPE  D VALUE '99991231' .

CONSTANTS : ZFB01_00 TYPE CHAR02 VALUE '00',
            ZFB01_01 TYPE CHAR02 VALUE '01',
            ZFB01_02 TYPE CHAR02 VALUE '02',
            ZFB01_03 TYPE CHAR02 VALUE '03',
            ZFB01_04 TYPE CHAR02 VALUE '04',
            ZFB01_05 TYPE CHAR02 VALUE '05',
            ZFB01_06 TYPE CHAR02 VALUE '06',
            ZFB01_07 TYPE CHAR02 VALUE '07',
            ZFB01_08 TYPE CHAR02 VALUE '08',
            ZFB01_09 TYPE CHAR02 VALUE '09',
            ZFB01_10 TYPE BSCHL  VALUE '10',
            ZFB01_11 TYPE BSCHL  VALUE '11',
            ZFB01_12 TYPE CHAR02 VALUE '12',
            ZFB01_21 TYPE BSCHL  VALUE '21',
            ZFB01_31 TYPE BSCHL  VALUE '31',
            ZFB01_40 TYPE BSCHL  VALUE '40',
            ZFB01_50 TYPE BSCHL  VALUE '50',
            ZFB01_70 TYPE BSCHL  VALUE '70',
            ZFB01_75 TYPE BSCHL  VALUE '75'.
