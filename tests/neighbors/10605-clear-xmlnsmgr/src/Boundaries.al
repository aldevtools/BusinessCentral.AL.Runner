// The boundaries around the error of AddNamespace('xmlns', ...): BC contains it at neither a guarded Codeunit.Run nor an
// isolated event, and a session StartSession started ends with it as with Error (corpus PR 3241,
// UlXmlnsPrefixSession.al).

table 61202 "CXM Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 61203 "CXM Declare"
{
    trigger OnRun()
    begin
        Declare();
    end;

    procedure Declare()
    var
        Manager: XmlNamespaceManager;
    begin
        Manager.AddNamespace('xmlns', 'urn:own');
    end;

    procedure Add(RowCode: Code[20])
    var
        Row: Record "CXM Row";
    begin
        Row.Code := RowCode;
        Row.Insert();
    end;
}

codeunit 61204 "CXM Session Write"
{
    trigger OnRun()
    var
        Declare: Codeunit "CXM Declare";
    begin
        Declare.Add('W');
        Declare.Declare();
    end;
}

codeunit 61205 "CXM Session Commit"
{
    trigger OnRun()
    var
        Declare: Codeunit "CXM Declare";
    begin
        Declare.Add('C');
        Commit();
        Declare.Add('W');
        Declare.Declare();
    end;
}

codeunit 61207 "CXM Events"
{
    [InternalEvent(false, true)]
    procedure OnIsolated()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CXM Events", 'OnIsolated', '', false, false)]
    local procedure DeclareOnIsolated()
    var
        Declare: Codeunit "CXM Declare";
    begin
        Declare.Declare();
    end;
}

codeunit 61206 "CXM Boundary Tests"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    local procedure RowsAfterSession(Id: Integer): Text
    var
        Row: Record "CXM Row";
        Found: Text;
        Waits: Integer;
    begin
        while IsSessionActive(Id) and (Waits < 300) do begin
            Sleep(100);
            Waits += 1;
        end;
        SelectLatestVersion();
        if Row.FindSet() then
            repeat
                Found += Row.Code + ';';
            until Row.Next() = 0;
        exit(Found);
    end;

    local procedure Run(CodeunitId: Integer; Expected: Text)
    var
        Row: Record "CXM Row";
        Id: Integer;
        Rows: Text;
    begin
        Row.DeleteAll();
        Commit();
        if not StartSession(Id, CodeunitId) then
            Error('StartSession answered false');
        Rows := RowsAfterSession(Id);
        if Rows <> Expected then
            Error('rows <%1>, expected <%2>', Rows, Expected);
    end;

    [Test]
    procedure SessionUncommittedRowIsGone()
    begin
        Run(Codeunit::"CXM Session Write", '');
    end;

    [Test]
    procedure SessionCommittedRowStays()
    begin
        Run(Codeunit::"CXM Session Commit", 'C;');
    end;

    [Test]
    procedure GuardedRunLetsTheErrorOut()
    begin
        if Codeunit.Run(Codeunit::"CXM Declare") then;
    end;

    [Test]
    procedure IsolatedEventLetsTheErrorOut()
    var
        Events: Codeunit "CXM Events";
    begin
        Events.OnIsolated();
    end;
}
