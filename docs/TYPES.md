# Type Reference Tables

## User Types

| Description         | Bits     | Type | Use |
| ------------------- | -------- | ---: | --- |
| Byte literal        | 00100001 |   33 |     |
| Byte array literal  | 00110001 |   49 |     |
| Byte constant       | 01100001 |   97 |     |
| Byte constant ref   | 01000001 |   65 |     |
| Byte variable       | 01101001 |  105 |     |
| Byte variable ref   | 01001001 |   73 |     |
| Byte array          | 01111001 |  121 |     |
| Byte array ref      | 01011001 |   89 |     |
| Byte queue          | 11111001 |  249 |     |
| Byte queue ref      | 11011001 |  217 |     |
| Int literal         | 00100011 |   35 |     |
| Int array literal   | 00110011 |   51 |     |
| Int constant        | 01100011 |   99 |     |
| Int constant ref    | 01000011 |   67 |     |
| Int variable        | 01101011 |  107 |     |
| Int variable ref    | 01001011 |   75 |     |
| Int array           | 01111011 |  123 |     |
| Int array ref       | 01011011 |   91 |     |
| Int queue           | 11111011 |  251 |     |
| Int queue ref       | 11011011 |  219 |     |
| String literal      | 00110101 |   53 |     |
| String constant     | 01110101 |  117 |     |
| String constant ref | 01010101 |   85 |     |
| String variable     | 01111101 |  125 |     |
| String variable ref | 01011101 |   93 |     |
| Function def        | 11100111 |  231 |     |
| Function ref        | 11000111 |  199 |     |
| Sub def             | 01100111 |  103 |     |
| Sub ref             | 01000111 |   71 |     |

## System Types

| Description       | Bits     | Type | Use                                                |
| ----------------- | -------- | ---: | -------------------------------------------------- |
| Line numbers      | 00100010 |   34 |                                                    |
| Line number ref   | 00000010 |    2 |                                                    |
| Line label        | 01110100 |  116 |                                                    |
| Line label ref    | 01010100 |   84 |                                                    |
| Subs and func     | 01000110 |   70 |                                                    |
| Byte parameter    | 01101000 |  104 |                                                    |
| Int parameter     | 01101010 |  106 |                                                    |
| String parameter  | 01011100 |   92 |                                                    |
| Anonymous byte    | 10101000 |  168 |                                                    |
| Anonymous int     | 10101010 |  170 |                                                    |
| Anonymous string  | 10111100 |  188 |                                                    |
| Anonymous pointer | 10001010 |  154 | used for return in mutating functions such as POKE |
