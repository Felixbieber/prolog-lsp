:- module(
             lsp,
             [lsp_start/0,
              lsp_register_handler/2,
              lsp_delete_handler/1,
              lsp_send_request/4,
              lsp_send_notification/2,
              lsp_log/3,
              lsp_log_level/1,
              lsp_activate_document_sync/0,
              lsp_get_document/3
              ]
         ).

:- use_module('../src/lsp_server', [
                                   server_loop/0
                               ]).

:- use_module('../src/lsp_handlers', [
                                register_handler/2,
                                delete_handler/1,
                                register_dummy_handlers/0
                            ]).

:- use_module('../src/lsp_messages', [
                                   build_notification/3,
                                   build_request/5,
                                   reset_states/0
                               ]).

:- use_module('../src/lsp_io', [
                                   send_message/1,
                                   detect_os/0
                               ]).

:- use_module('../src/lsp_logging', [
                                   log_message/3,
                                   set_log_level/1,
                                   activate_client_loging/0
                               ]).

:- use_module('../src/lsp_documents', [
                                   activate_sync/0,
                                   get_document/3
                               ]).

% ensures that the handler is called from the correct module
:- meta_predicate lsp_register_handler(?, :).

% module containing all API predicates

% ----------

%% lsp_start
%
% calls the os detection, resets all states, registers dummy
% handlers and starts the server loop

lsp_start :-
    log_message('Starting server...~n', [], 3),
    detect_os,
    reset_states,
    register_dummy_handlers,
    activate_client_loging,
    server_loop,
    log_message('Shutting down server...~n', [], 5),
    halt(0).


%% lsp_register_handler(+Method, +Predicate)
%
% registers Predicate to be called when the client
% sends a message with Method.
% Predicate must be in the same module as the 
% lsp_register_handler call and must have the following
% format:
%
% If Method is a request -> predicate_name(+Params, -Reply),
% where reply must have a type wrapper
% Reply is automatically inserted into a json Reply into the 'result=' field
% with the corresponding ID and must have a type wrapper
% (e.g. number(), string(), json([key=wrapper(value),...]), array()).
% Reply can also be an error with the format error(Code, Errormessage)
% with Code being a valid errorcode and Errormessage beign the error
% message.
%
% If Method is a notification -> predicate_name(+Params)
%
% If the Server intends to send requests to the client, a 
% handler for the method 'response' must be registered, to
% which the clients responses will be automatically dispatched.
% This handler must have the following format: 
% prediacte_name(+Id, +Method, +Context, +Response), where Id is
% the ID that was created by the lsp_send_request call, Method is
% the method of the request, Context the additional information
% that was sent with lsp_send_request, and Response is the part of
% clients response sent via the 'result' part (result=Response)
% either with an error() or a result() wrapper 
%
% Params is given as a list of parameters with type wrappers.
% (example: [key=string(value),key2=number(value2)])
% If the request/notification didn't include any parameters,
% Params is an empty list.

lsp_register_handler(Method, Predicate) :-
    register_handler(Method, Predicate).

%% lsp_delete_handler(+Method)
%
% removes the handler that was registered for Method

lsp_delete_handler(Method) :-
    delete_handler(Method).


%% lsp_send_request(+Method, +Params, +Context, -Id)
%
% sends a request that includes Method and Params to the
% client. Context is additional information the Server can
% add that will be sent to the handler when the response is
% being processed. Id is automatically created and can be
% accessed by the caller.
% Params must be a list and include type wrappers.
% If Params is an empty list [], the params field will be
% omitted from the request
% Example:
% lsp_send_request(methodname, [key=string(value)], content, Id)

lsp_send_request(Method, Params, Context, Id) :-
    build_request(Method, Params, Id, Context, Message),
    send_message(Message).

%% lsp_send_notification(+Method, +Params)
%
% sends a notification that includes Method and Params to the
% client. Params must be a list and include type wrappers.
% If Params is an empty list [], the params field will be
% omitted from the notification
% Example:
% lsp_send_notification(methodname, [key=string(value)])

lsp_send_notification(Method, Params) :-
    build_notification(Method, Params, Message),
    send_message(Message).


%% lsp_log(+Message, +Args, +Level)
%
% Creates a message out of Message and Args
% and logs it. If Level is within the log level
% set in lsp_log_level, the log message is sent to
% the client as well.

lsp_log(Message, Args, Level) :-
    log_message(Message, Args, Level).

%% lsp_log_level(+Level)
%
% Sets the current log level to Level.
% Log messages that have a log level smaller or equal to
% Level are logged and sent to the client as log messages.
% Log messages that have a log level greater than Level
% are only logged locally.
% Options are:
% 0 - None
% 1 - Error
% 2 - Warning
% 3 - Info (Default)
% 4 - Log

lsp_log_level(Level) :-
    set_log_level(Level).


%% lsp_activate_document_sync
%
% Activates the library's document synchronization.
% Uses full sync.
% If not activated, the Server must register handlers for
% the document synchronization methods 'textDocument/didOpen',
% 'textDocument/didChange' and 'textDocument/didClose'.

lsp_activate_document_sync :-
    activate_sync.


%% lsp_get_document(+Uri, -Version, -Text)
%
% Retrieves the Version and Text of the Document associated with
% Uri. 
% If no document with Uri can be found, Version is set to -1 and
% Text to error('Document not found').
% Only works if the library's document sync has been activated.
% Otherwise, Version is set to -2 and Text to
% error('Document sync is not activated').

lsp_get_document(Uri, Version, Text) :-
    get_document(Uri, Version, Text).
