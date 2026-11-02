:- module(
             test_documents,
             [run_tests_documents/0]
         ).

:- use_module('../src/lsp_documents', [
                                   activate_sync/0,
                                   get_document/3
                               ]).

% Tests for lsp_documents.pl.


run_tests_documents :-
    lsp_logging:set_log_level(0),
    test_sync_deactivated,
    activate_sync,
    test_did_open,
    test_did_change,
    test_did_close,
    write('all documents tests successful.'),
    nl,
    nl.
    

test_sync_deactivated :-
    get_document(filepath, Version, _),
    Version == -2,
    write('test sync deactivated: success'),
    nl.

test_did_open :-
    Docjson = [
                  textDocument=json([
                                    uri=string(filepath),
                                    version=number(1),
                                    text=string(documenttext)
                                ])
              ],
    lsp_documents:handle_did_open(Docjson),
    get_document(filepath, Version, Text),
    Version == 1,
    Text == 'documenttext',
    write('test did open: success'),
    nl.

test_did_change :-
    Docjson = [
                  textDocument=json([
                                    uri=string(filepath),
                                    version=number(2)
                                ]),
                  contentChanges=array([json([
                                       text=string(updatedtext)
                                   ])])
              ],
    lsp_documents:handle_did_change(Docjson),
    get_document(filepath, Version, Text),
    Version == 2,
    Text == updatedtext,
    write('test did change: success'),
    nl.

test_did_close :-
    Docjson = [
                  textDocument=json([
                                    uri=string(filepath)
                                ])
              ],
    lsp_documents:handle_did_close(Docjson),
    get_document(filepath, Version, _),
    Version == -1,
    write('test did close: success'),
    nl.
