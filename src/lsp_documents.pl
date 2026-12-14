:- module(
             lsp_documents,
             [activate_sync/0,
              get_document/3]
         ).

:- use_module('../src/lsp_handlers', [register_handler/2]).
:- use_module('../src/lsp_logging', [log_message/3]).

:- dynamic document_sync_enabled/0.
:- dynamic open_document/3.

% module for document management

% ----------

%% activate_sync
%
% activates the library's document sync by registering
% handlers for the didOpen, didChange and didClose LSP Methods

activate_sync :-
    assertz(document_sync_enabled),
    register_handler('textDocument/didOpen', handle_did_open),
    register_handler('textDocument/didChange', handle_did_change),
    register_handler('textDocument/didClose', handle_did_close),
    log_message('Document sync activated.~n', [], 3).


% handle_did_open(+Params)
%
% handler for didOpen, stores the uri, version and
% text of the opened document as an instance of open_document/3

handle_did_open(Params) :-
    member(textDocument=json(Docparams), Params),
    member(uri=string(Uri), Docparams),
    member(version=number(Version), Docparams),
    member(text=string(Text), Docparams),
    assertz(open_document(Uri, Version, Text)),
    log_message('Document ~w opened.~n', [Uri], 4).


% handle_did_change(+Param)
%
% updates the stored instance of the opened document
% with the new version and text

handle_did_change(Params) :-
    member(textDocument=json(Document), Params),
    member(uri=string(Uri), Document),
    member(version=number(Newversion), Document),
    member(contentChanges=array(Changes), Params),
    member(json(Changes2), Changes),
    member(text=string(Newtext), Changes2),
    retractall(open_document(Uri, _, _)),
    assertz(open_document(Uri, Newversion, Newtext)),
    log_message('Document ~w changed.~n', [Uri], 4).


% handle_did_close(+Params)
%
% removes the stored instance of the opened document

handle_did_close(Params) :-
    member(textDocument=json(Docparams), Params),
    member(uri=string(Uri), Docparams),
    retractall(open_document(Uri, _, _)),
    log_message('Document ~w closed.~n', [Uri], 4).


%% get_document(+Uri, -Version, -Text)
%
% Uses Uri to get the Version and Text of the document.
% If no open document with Uri can be found, Version is
% set to -1 and Text to error('Document not found').
% If document sync is deactivated, Version is set to -2
% and Text to error('Document sync is not activated').

get_document(Uri, Version, Text) :-
    (
        document_sync_enabled
    ->
        (
            open_document(Uri, Version, Text)
        ->
            true
        ;
            Version = -1,
            Text = error('Document not found'),
            log_message('Requested document ~w could not be found.~n', [Uri], 4)
        )
    ;
        Version = -2,
        Text = error('Document sync is not activated')
    ).