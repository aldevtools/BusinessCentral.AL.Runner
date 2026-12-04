// An app on the stub's app only uses the stub by its namespace-qualified name (shape of corpus MvXvStubRuntime.al, codeunits
// 95860 to 95862, corpus PR 1939).
namespace NB.StubRuntime;

codeunit 50391 "NB Stub Insert"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.Init();
        Row.Id := 1;
        Row.Name := 'from V';
        Row.Insert();
        Row.Reset();
        Row.Init();
        Row.Id := 2;
        Row.Name := CopyStr('count=' + Format(Row.Count()), 1, 30);
        Row.Insert();
    end;
}

codeunit 50392 "NB Stub Get"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
        Found: Boolean;
        Seen: Text;
    begin
        Found := Row.Get(10);
        Seen := Row.Name;
        Row.Init();
        Row.Id := 11;
        Row.Name := CopyStr('get=' + Format(Found) + ':' + Seen, 1, 30);
        Row.Insert();
    end;
}

codeunit 50393 "NB Stub Field"
{
    trigger OnRun()
    var
        Row: Record NB.StubRuntime."NB Ns Row";
    begin
        Row.Init();
        Row.Id := 20;
        Row."Stub Note" := 'note';
        Row.Name := CopyStr('mem=' + Row."Stub Note", 1, 30);
        Row.Insert();
    end;
}
