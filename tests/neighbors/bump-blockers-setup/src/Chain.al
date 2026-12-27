// Chains of sessions that start each other: through the company open (codeunit "NB Open" calls Step) and through OnRun.
codeunit 50112 "NB Chain"
{
    var
        Note: Codeunit "NB Note";

    // Notes 'open' and starts the next session until the chain has `Sessions` of them; notes the answer.
    procedure Step(Sessions: Integer; Object: Integer)
    var
        Seen: Record "NB Seen";
        Id: Integer;
    begin
        if Seen.Count() >= Sessions then
            exit;
        Note.Add('open');
        Commit();
        ClearLastError();
        if StartSession(Id, Object) then
            Note.Add('yes')
        else
            Note.Add(GetLastErrorCode());
    end;

    // The statement form.
    procedure Statement(Sessions: Integer)
    var
        Seen: Record "NB Seen";
        Id: Integer;
    begin
        if Seen.Count() < Sessions then begin
            Note.Add('open');
            Commit();
            StartSession(Id, Codeunit::"NB Started");
        end;
    end;

    // Starts a session that notes its own id, and notes the id the call returned.
    procedure NotedStart(Object: Integer)
    var
        Id: Integer;
    begin
        Commit();
        if StartSession(Id, Object) then
            Note.Add(StrSubstNo('out%1', Format(Id, 0, 9)));
    end;

    // `Calls` calls stay open while the step runs.
    procedure Deep(Calls: Integer; Sessions: Integer; Object: Integer)
    begin
        if Calls > 1 then
            Deep(Calls - 1, Sessions, Object)
        else
            Step(Sessions, Object);
    end;
}

codeunit 50113 "NB Next 13"
{
    trigger OnRun()
    var
        Chain: Codeunit "NB Chain";
    begin
        Chain.Step(13, Codeunit::"NB Next 13");
    end;
}

codeunit 50114 "NB Next Endless"
{
    trigger OnRun()
    var
        Chain: Codeunit "NB Chain";
    begin
        Chain.Step(1000000, Codeunit::"NB Next Endless");
    end;
}

codeunit 50115 "NB Next Deep"
{
    trigger OnRun()
    var
        Chain: Codeunit "NB Chain";
    begin
        Chain.Deep(700, 3, Codeunit::"NB Next Deep");
    end;
}

codeunit 50116 "NB Next Record"
{
    trigger OnRun()
    var
        Seen: Record "NB Seen";
        Id: Integer;
    begin
        if StartSession(Id, Codeunit::"NB Started", CompanyName(), Seen) then;
    end;
}

codeunit 50117 "NB Next Timeout"
{
    trigger OnRun()
    var
        Seen: Record "NB Seen";
        Id: Integer;
    begin
        if StartSession(Id, Codeunit::"NB Started", CompanyName(), Seen, 60000) then;
    end;
}

codeunit 50118 "NB Next Fails"
{
    trigger OnRun()
    var
        Id: Integer;
    begin
        if StartSession(Id, Codeunit::"NB Fails") then;
    end;
}

codeunit 50122 "NB Noted"
{
    trigger OnRun()
    var
        Note: Codeunit "NB Note";
    begin
        Note.Add(StrSubstNo('in%1', Format(SessionId(), 0, 9)));
    end;
}

codeunit 50123 "NB Noted Nests"
{
    trigger OnRun()
    var
        Chain: Codeunit "NB Chain";
        Note: Codeunit "NB Note";
    begin
        Note.Add(StrSubstNo('in%1', Format(SessionId(), 0, 9)));
        Chain.NotedStart(Codeunit::"NB Noted");
    end;
}

codeunit 50121 "NB Fails"
{
    trigger OnRun()
    begin
        Error('no');
    end;
}
