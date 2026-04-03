:- use_module(library(http/http_server)).
:- use_module(library(charsio)).
:- use_module(library(lists)).
:- use_module(library(reif)).
:- use_module(library(pairs)).
:- use_module(library(os)).

% extra deps
:- use_module('deps/teruel/teruel.pl').
:- use_module('deps/postgresql-prolog/postgresql.pl').

% only used by client code
:- use_module(library(clpz)).
:- use_module(library(dcgs)).
:- use_module(library(lists)).
:- use_module(library(debug)).
:- use_module(library(lambda)).
:- use_module(library(si)).
:- use_module(library(dif)).

% getenv with defaults
getenv(Key, Value, _Default) :- getenv(Key, Value), !.
getenv(_Key, Default, Default).

db(DB) :-
  getenv("DBHOST", Host, "localhost"),
  atom_chars(HostAtom, Host),
  getenv("DBPORT", Port, "5432"),
  number_chars(PortNum, Port),
  getenv("DBNAME", Name, "bbs"),
  getenv("DBUSER", User, "postgres"),
  getenv("DBPASS", Pass, "postgres"),
  postgresql:connect(User, Pass, HostAtom, PortNum, Name, DB), !.

%db(_) :- throw("Failed to connect to the database"). % TODO: this should stop http_listen, right? instead it hangs up

db(_) :- p("Failed to connect to the database"), halt(1). % TODO: well, this definitely should exit, but it doesn't

run :-
  db(DB),
  getenv("PORT", Port, "7890"),
  number_chars(PortNum, Port),
  http_listen(PortNum, [
    % dev helpers
    %get(reload, reload),

    % main
    get(/, get_home(DB)),
    get('style.css', get_file("style.css")),
    post(threads, post_thread(DB)),
    get(threads/ThreadId, get_thread(DB, ThreadId)),
    post(threads/ThreadId, post_reply(DB, ThreadId))
  ]).

reload(_Req, Resp) :-
  %[server],
  consult(server),
  http_body(Resp, text("ok")).

list_pairs_([], _, []).
list_pairs_([L|Ls], Keys, [P|Ps]) :-
  pairs_keys_values(P, Keys, L),
  list_pairs_(Ls, Keys, Ps).

get_file(File, _Request, Response) :-
  http_status_code(Response, 200),
  http_body(Response, file(File)).

push_errors(Response, Term) :-
  catch(
    (
      (call(Term), http_status_code(Response, 200))
      ; (http_body(Response, text("Not found")), http_status_code(Response, 404))
    ),
    error(Error, _),
    (
      http_status_code(Response, 400),
      write_term_to_chars(Error, [], ErrorText),
      http_body(Response, text(ErrorText))
    )
  ).

% print term in nice format
p(X) :-
  write_term(user_output, X, [double_quotes(true)]).

get_home(DB, _Request, Response) :-
  http_status_code(Response, 200),
  sql(DB, [select(id, title, text, tags, updated_at), from(threads), order_by(desc(id))], data(ThreadsL)),
  list_pairs_(ThreadsL, ["id", "title", "text", "tags", "updated_at"], Threads),
  render("templates/index.html", ["threads"-Threads], Rendered),
  http_body(Response, text(Rendered)).

post_thread(DB, Request, Response) :-
  http_body(Request, form(RequestBody)),
  push_errors(Response, (
    member("title"-Title, RequestBody),
    member("text"-Text, RequestBody),
%    member("tags"-TagsStr, RequestBody),
%    phrase(tags(Tags), TagsStr),
    sql(DB, [
      insert_into(threads, [title, text]),
      values(Title, Text),
      returning(id,title,text)
    ], data([[Id, Title, Text]])),
    render("templates/thread-preview.html", ["thread"-["id"-Id, "title"-Title, "text"-Text]], Rendered),
    %http_headers(Request, Headers),
    %p(Id),
    phrase(("/threads/", Id), NewUrl),
    http_headers(Response, ["HX-Redirect"-NewUrl]),
%    p(Headers),
    http_body(Response, text(Rendered))
  )).

not_null([_|_]).

get_thread(DB, ThreadId, _Request, Response) :-
  push_errors(Response, (
    not_null(ThreadId),
    sql(DB, [
        select(title, text),
        from(threads),
        where(id=ThreadId)
      ],
      data([[Title, Text]])
    ),
    sql(DB, [
        select(id, text),
        from(replies),
        where(thread_id=ThreadId),
        order_by(asc(id))
      ],
      data(RepliesL)
    ),
    list_pairs_(RepliesL, ["id", "text"], Replies),
    render("templates/thread.html", [
      "replies"-Replies,
      "thread"-["id"-ThreadId, "title"-Title, "text"-Text]
    ], Rendered),
    http_body(Response, text(Rendered))
  )).

post_reply(DB, ThreadId, Request, Response) :-
  http_body(Request, form(RequestBody)),
  push_errors(Response, (
    member("text"-Text, RequestBody),
    sql(DB, [
      insert_into(replies, [thread_id, text]),
      values(ThreadId, Text),
      returning(id, text)
    ], data([[Id, Text]])),
    render("templates/reply.html", ["reply"-["id"-Id, "text"-Text]], Rendered),
    http_body(Response, text(Rendered))
  )).

% helpers

tags([]) --> [].
tags([T]) --> tag(T).
tags([T|R]) --> tag(T), ",", tags(R).

tag(T) --> ws, tag_(T), ws.

tag_([]) --> [].
tag_([C|R]) --> [C], { char_type(C, alnum) }, tag__(R).

tag__([C]) --> [C], { char_type(C, alnum) }.
tag__([C|R]) --> [C], { dif(C, ',') }, tag__(R).

ws --> [].
ws --> [C], { char_type(C, whitespace) }, ws.
