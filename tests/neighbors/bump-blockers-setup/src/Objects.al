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
        Note: Codeunit "NB Note";
        Id: Integer;
    begin
        case Note.Mode() of
            'open':
                Note.Add('open');
            'order':
                Note.Add('app');
            'open-error':
                begin
                    Note.Add('gone');
                    Error('boom');
                end;
            'session':
                StartSession(Id, Codeunit::"NB Child");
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnLogin()
    var
        Note: Codeunit "NB Note";
    begin
        if Note.Mode() = 'login' then
            Note.Add('login');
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
