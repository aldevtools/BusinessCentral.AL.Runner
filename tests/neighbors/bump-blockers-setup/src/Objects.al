table 50100 "NB Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Mode; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

table 50102 "NB Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; E; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 50100 "NB Note"
{
    procedure Add(E: Text)
    var
        Seen: Record "NB Seen";
    begin
        Seen.E := CopyStr(E, 1, MaxStrLen(Seen.E));
        Seen.Insert();
    end;

    procedure Mode(): Text
    var
        Setup: Record "NB Setup";
    begin
        if Setup.Get(1) then
            exit(Setup.Mode);
    end;
}

codeunit 50101 "NB Started"
{
    trigger OnRun()
    var
        Note: Codeunit "NB Note";
    begin
        Note.Add('run');
    end;
}

codeunit 50102 "NB Host Values"
{
    trigger OnRun()
    var
        Note: Codeunit "NB Note";
    begin
        Note.Add(StrSubstNo('%1 %2 [%3] %4 %5', Format(GuiAllowed(), 0, 9), Format(CurrentClientType()), ApplicationArea(), Format(WorkDate(), 0, 9), GlobalLanguage()));
    end;
}

codeunit 50103 "NB Child"
{
    trigger OnRun()
    var
        Note: Codeunit "NB Note";
    begin
        Note.Add('child');
    end;
}

xmlport 50100 "NB Import"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Other; "NB Other")
            {
                UseTemporary = true;
                MinOccurs = Zero;
                fieldelement(Id; Other.Id) { }
                fieldelement(E; Other.E) { }
            }
        }
    }
}

xmlport 50101 "NB Import Rows"
{
    Direction = Import;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            tableelement(Other; "NB Other")
            {
                MinOccurs = Zero;
                fieldelement(Id; Other.Id) { }
                fieldelement(E; Other.E) { }
            }
        }
    }
}

codeunit 50104 "NB Empty"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50110 "NB Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Other: Record "NB Other";
        Left: Record "NB Left";
        Trig: Record "NB Trig";
        Flag: Record "NB Flag";
        Chain: Codeunit "NB Chain";
        Memo: Codeunit "NB Memo";
        Note: Codeunit "NB Note";
        Id: Integer;
    begin
        case Note.Mode() of
            'open':
                Note.Add('open');
            'order', 'order-apps':
                Note.Add('app');
            'init':
                Note.Add('open');
            'open-error':
                begin
                    Note.Add('gone');
                    Error('boom');
                end;
            'session':
                begin
                    Done();
                    StartSession(Id, Codeunit::"NB Child");
                end;
            'area':
                begin
                    Done();
                    ApplicationArea('#Basic');
                    StartSession(Id, Codeunit::"NB Area");
                end;
            'insert-session':
                begin
                    Done();
                    Other.Id := 1;
                    Other.Insert();
                    if StartSession(Id, Codeunit::"NB Empty") then
                        Note.Add('after');
                end;
            'modify-session':
                begin
                    Done();
                    Other.Get(9);
                    Other.E := 'changed';
                    Other.Modify();
                    if StartSession(Id, Codeunit::"NB Empty") then
                        Note.Add('after');
                end;
            'open-asserterror':
                begin
                    Note.Add('gone');
                    asserterror Error('boom');
                end;
            'refused':
                begin
                    Note.Add('gone');
                    Commit();
                    WorkDate(ClosingDate(Today()));
                end;
            'import':
                if TryImport(Xmlport::"NB Import", '<Root></Root>') then
                    Note.Add('imported');
            'import-row':
                if TryImport(Xmlport::"NB Import Rows", '<Root><Other><Id>5</Id><E>five</E></Other></Root>') then
                    Note.Add(StrSubstNo('imported %1', Other.Count()))
                else
                    Note.Add('not imported');
            'ids-open':
                begin
                    Done();
                    Chain.NotedStart(Codeunit::"NB Noted");
                end;
            'depth1':
                Chain.Statement(1);
            'depth2':
                Chain.Statement(2);
            'depth5':
                Chain.Statement(5);
            'statement17':
                Chain.Statement(17);
            'depth17':
                Chain.Step(17, Codeunit::"NB Started");
            'depth1000':
                Chain.Step(1000, Codeunit::"NB Started");
            'endless':
                Chain.Step(1000000, Codeunit::"NB Started");
            'deep-calls':
                Chain.Deep(700, 3, Codeunit::"NB Started");
            'sleep':
                begin
                    Sleep(2000);
                    Note.Add('slept');
                end;
            'unknown-table':
                if Left.IsEmpty() then
                    Note.Add('empty')
                else
                    Note.Add('rows');
            'unknown-storage':
                if IsolatedStorage.Contains('nb', DataScope::Module) then
                    Note.Add('stored')
                else
                    Note.Add('nothing stored');
            'setup-in-open':
                begin
                    Memo.Put();
                    Trig.DeleteAll();
                end;
            'setup-after-open':
                begin
                    Flag.Id := 1;
                    Flag.Insert();
                end;
        end;
    end;

    // The session this one starts opens its company too: it finds the mode taken and does nothing.
    local procedure Done()
    var
        Setup: Record "NB Setup";
    begin
        Setup.DeleteAll();
        Commit();
    end;

    [TryFunction]
    local procedure TryImport(Port: Integer; Data: Text)
    var
        Temp: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        Temp.CreateOutStream(OutS);
        OutS.WriteText(Data);
        Temp.CreateInStream(InS);
        if not Xmlport.Import(Port, InS) then
            Error('import failed');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompleted()
    var
        Note: Codeunit "NB Note";
    begin
        case Note.Mode() of
            'open':
                Note.Add('completed');
            'completed-error':
                Note.Add('kept');
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnInitialization()
    var
        Note: Codeunit "NB Note";
    begin
        case Note.Mode() of
            'init':
                Note.Add('init');
            'init-error':
                Error('boom');
            'init-rollback':
                begin
                    Note.Add('committed');
                    Commit();
                    Note.Add('gone');
                    Error('boom');
                end;
            'open-asserterror':
                Note.Add('init');
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnLogin()
    var
        Note: Codeunit "NB Note";
    begin
        case Note.Mode() of
            'login':
                Note.Add('login');
            'login-error':
                begin
                    Note.Add('kept');
                    Commit();
                    Note.Add('gone');
                    Error('boom');
                end;
        end;
    end;
}

codeunit 50111 "NB Completed Error"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompleted()
    var
        Note: Codeunit "NB Note";
    begin
        if Note.Mode() = 'completed-error' then begin
            Note.Add('gone');
            Error('boom');
        end;
    end;
}

table 50103 "NB Left"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

table 50104 "NB Trig"
{
    fields { field(1; Id; Integer) { AutoIncrement = true; } }
    keys { key(PK; Id) { } }
}

table 50105 "NB Trig Later"
{
    fields { field(1; Id; Integer) { AutoIncrement = true; } }
    keys { key(PK; Id) { } }
}

table 50106 "NB Trig Log"
{
    fields { field(1; Id; Integer) { AutoIncrement = true; } }
    keys { key(PK; Id) { } }
}

table 50107 "NB Flag"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

codeunit 50105 "NB Memo"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Put()
    begin
        N := 7;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 50106 "NB Ask"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Flag: Record "NB Flag";
        Memo: Codeunit "NB Memo";
    begin
        if TableId = Database::"NB Trig" then
            OnDatabaseInsert := Memo.Get() = 7;
        if TableId = Database::"NB Trig Later" then
            OnDatabaseInsert := not Flag.IsEmpty();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var
        Log: Record "NB Trig Log";
    begin
        if (RecRef.Number = Database::"NB Trig") or (RecRef.Number = Database::"NB Trig Later") then
            Log.Insert();
    end;
}

codeunit 50107 "NB Insert Trig"
{
    trigger OnRun()
    var
        Trig: Record "NB Trig";
        Note: Codeunit "NB Note";
    begin
        Trig.Insert();
        Note.Add('run');
    end;
}

codeunit 50109 "NB Area"
{
    trigger OnRun()
    var
        Note: Codeunit "NB Note";
    begin
        Note.Add('[' + ApplicationArea() + ']');
    end;
}
