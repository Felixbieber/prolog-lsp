:- module(
             lsp_server,
             [server_loop/0]
         ).

:- use_module('../src/lsp_io', [
                                   read_message/1,
                                   send_message/1
                               ]).

:- use_module('../src/lsp_messages', [
                                   process_message/2
                               ]).

:- use_module('../src/lsp_logging', [
                                   log_message/3
                               ]).

% module containing the server loop

% ----------

%% server_loop
%
% Event-Loop that waits for messages from the client,
% processes them, and handles the server's response

server_loop :-
    read_message(Message),
    process_message(Message, Reply),
    handle_reply(Reply).

% handle_reply(+Reply)
%
% if Reply is 'exit' -> the loop ends
% if Reply is 'ignore' -> server_loop is called
% Otherwise, Reply is sent to the client and
% server_loop is called

handle_reply('exit') :-
    !,
    log_message('Exit message received.~n', [], 3),
    halt(0).
handle_reply('ignore') :-
    !,
    server_loop.
handle_reply(Reply) :-
    send_message(Reply),
    server_loop.