# API documentation

`lsp_start/0`

calls the os detection, resets all states, registers dummy
handlers and starts the server loop
<br><br>

`lsp_register_handler(+Method, +Predicate)`

registers Predicate to be called when the client
sends a message with Method.
Predicate must be in the same module as the 
lsp_register_handler call and must have the following
format:

If Method is a request -> predicate_name(+Params, -Reply),
where reply must have a type wrapper
Reply is automatically inserted into a json Reply into the 'result=' field
with the corresponding ID and must have a type wrapper
(e.g. number(), string(), json([key=wrapper(value),...]), array()).
Reply can also be an error with the format error(Code, Errormessage)
with Code being a valid errorcode and Errormessage beign the error
message.

If Method is a notification -> predicate_name(+Params)

If the Server intends to send requests to the client, a 
handler for the method 'response' must be registered, to
which the clients responses will be automatically dispatched.
This handler must have the following format: 
prediacte_name(+Id, +Method, +Context, +Response), where Id is
the ID that was created by the lsp_send_request call, Method is
the method of the request, Context the additional information
that was sent with lsp_send_request, and Response is the part of
clients response sent via the 'result' part (result=Response)
either with an error() or a result() wrapper 

Params is given as a list of parameters with type wrappers.
(example: [key=string(value),key2=number(value2)])
If the request/notification didn't include any parameters,
Params is an empty list.
<br><br>

`lsp_delete_handler(+Method)`

removes the handler that was registered for Method
<br><br>

`lsp_send_request(+Method, +Params, +Context, -Id)`

sends a request that includes Method and Params to the
client. Context is additional information the Server can
add that will be send to the handler when the response is
being processed. Id is automatically created and can be
accessed by the caller.
Params must be a list and include type wrappers.
If Params is an empty list [], the params field will be
omitted from the request
Example:
lsp_send_request(methodname, [key=string(value)], content, Id)
<br><br>

`lsp_send_notification(+Method, +Params)`

sends a notification that includes Method and Params to the
client. Params must be a list and include type wrappers.
If Params is an empty list [], the params field will be
omitted from the notification
Example:
lsp_send_notification(methodname, [key=string(value)])
<br><br>

`lsp_log(+Message, +Args, +Level)`

Creates a message out of Message and Args
and logs it. If Level is within the log level
set in lsp_log_level, the log message is send to
the client as well.
<br><br>

`lsp_log_level(+Level)`

Sets the current log level to Level.
Log messages that have a log level smaller or equal to
Level are logged and send to the client as log messages.
Log messages that have a log level greater than Level
are only logged locally.
Options are:
0 - None
1 - Error
2 - Warning
3 - Info (Default)
4 - Log
<br><br>

`lsp_activate_document_sync/0`

Activates the library's document synchronization.
Uses full sync.
If not activated, the Server must register handlers for
the document synchronization methods 'textDocument/didOpen',
'textDocument/didChange' and 'textDocument/didClose'.
<br><br>

`lsp_get_document(+Uri, -Version, -Text)`

Retrieves the Version and Text of the Document associated with
Uri. 
If no document with Uri can be found, Version is set to -1 and
Text to error('Document not found').

Only works if the library's document sync has been activated.
Otherwise, Version is set to -2 and Text to
error('Document sync is not activated').