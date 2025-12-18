FUNCTION-POOL ZCFB01.                       "MESSAGE-ID ..

* INCLUDE LZCFB01D...                        " Local class definition


*DATA : it_data TYPE TABLE OF zcfbt1111.

*TYPES: zfb01 .

TYPES: BEGIN OF ts_recv,
         email TYPE string,
         name  TYPE string,
       END OF ts_recv.
DATA gs_recv TYPE ts_recv.
