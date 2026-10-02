:- module(
             lsp_utils,
             [
                 read_stream_to_codes/2,
                 read_stream_to_bytes/2,
                 utf8_bytes_to_codes/2,
                 utf8_codes_to_bytes/2
             ]
         ).

:- use_module(library(lists)).

% auxiliary predicates

%% read_stream_to_codes(+Stream, -Codes)
%
% reads Stream until EOF, returns list of Codes

read_stream_to_codes(Stream, Codes) :-
    read_stream_to_codes(Stream, Codes, []).
read_stream_to_codes(Stream, Codes, Acc) :-
    get_code(Stream, Code),
    (
        Code =:= -1 ->
        reverse(Acc, Codes)
    ;
        read_stream_to_codes(Stream, Codes, [Code|Acc])
    ).


%% read_stream_to_bytes(+Stream, -Bytes)
%
% reads Stream until EOF, stores all bytes
% in Bytes

read_stream_to_bytes(Stream, Bytes) :-
    read_bytes(Stream, Bytes).

read_bytes(Stream, []) :-
    at_end_of_stream(Stream), !.
read_bytes(Stream, [Byte | Rest]) :-
    get_byte(Stream, Byte),
    read_bytes(Stream, Rest).


%% utf8_bytes_to_codes(+Bytes, -Codes)
%
% Bytes is a list of UTF-8 bytes, Codes
% is the same list converted into unicode

utf8_bytes_to_codes([], []).
utf8_bytes_to_codes([B1|Bytes], [Code|Codes]) :-
    % single byte UTF-8 is identical with unicode
    B1 =< 127, !,
    Code = B1,
    utf8_bytes_to_codes(Bytes, Codes).
utf8_bytes_to_codes([B1, B2|Bytes], [Code|Codes]) :-
    % 2-byte UTF-8 is identified via the leading bits,
    % leading bits are cut off, and both bytes are concatenated
    B1 >= 192, B1 =< 223, !,
    Code is
            ((B1 /\ 31) << 6)
        \/
            (B2 /\ 63),
    utf8_bytes_to_codes(Bytes, Codes).
utf8_bytes_to_codes([B1, B2, B3|Bytes], [Code|Codes]) :-
    % the same principle with 3-byte UTF-8
    B1 >= 224, B1 =< 239, !,
    Code is
            ((B1 /\ 15) << 12)
        \/
            ((B2 /\ 63) << 6)
        \/
            (B3 /\ 63),
    utf8_bytes_to_codes(Bytes, Codes).
utf8_bytes_to_codes([B1, B2, B3, B4|Bytes], [Code|Codes]) :-
    % the same principle with 4-byte UTF-8
    B1 >= 240, B1 =< 247, !,
    Code is
            ((B1 /\ 7) << 18)
        \/
            ((B2 /\ 63) << 12)
        \/
            ((B3 /\ 63) << 6)
        \/
            (B4 /\ 63),
    utf8_bytes_to_codes(Bytes, Codes).


%% utf8_codes_to_bytes(+Codes, -Bytes)
%
% Codes is a list of unicode codes, Bytes
% is the same list converted into UTF-8 bytes

utf8_codes_to_bytes([], []).
utf8_codes_to_bytes([Code|Codes], [Byte|Bytes]) :-
    % the first 128 codes are the same
    Code =< 127, !,
    Byte = Code,
    utf8_codes_to_bytes(Codes, Bytes).
utf8_codes_to_bytes([Code|Codes], [B1, B2|Bytes]) :-
    % 5 bits are used for the leading bits
    % -> codes up to 2^11 need two bytes
    Code =< 2047, !,
    B1 is 192 \/ (Code >> 6),
    B2 is 128 \/ (Code /\ 63),
    utf8_codes_to_bytes(Codes, Bytes).
utf8_codes_to_bytes([Code|Codes], [B1, B2, B3|Bytes]) :-
    % codes up to 2^16 need three bytes
    Code =< 65535, !,
    B1 is 224 \/ (Code >> 12),
    B2 is 128 \/ ((Code >> 6) /\ 63),
    B3 is 128 \/ (Code /\ 63),
    utf8_codes_to_bytes(Codes, Bytes).
utf8_codes_to_bytes([Code|Codes], [B1, B2, B3, B4|Bytes]) :-
    % the rest needs four bytes
    B1 is 240 \/ (Code >> 18),
    B2 is 128 \/ ((Code >> 12) /\ 63),
    B3 is 128 \/ ((Code >> 6) /\ 63),
    B4 is 128 \/ (Code /\ 63),
    utf8_codes_to_bytes(Codes, Bytes).
