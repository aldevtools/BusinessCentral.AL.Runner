// Shapes that stay as main answers them (the entry predicate is the raised login only): no login subscriber reads what
// Microsoft's login code writes, so the login is not raised and an own OnAfterInitialization subscriber is not called.
// Not measured by the corpus: main's result is kept.
codeunit 50351 "TO Log"
{
    SingleInstance = true;

    var
        Events: Text;

    procedure Add(Name: Text)
    begin
        if Events <> '' then
            Events += ';';
        Events += Name;
    end;

    procedure Seen(): Text
    begin
        exit(Events);
    end;
}

codeunit 50352 "TO Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        Log: Codeunit "TO Log";
    begin
        Log.Add('OnAfterInitialization');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnCompanyOpen()
    var
        Log: Codeunit "TO Log";
    begin
        Log.Add('OnCompanyOpen');
    end;
}

codeunit 50353 "TO Tests"
{
    Subtype = Test;

    // Main's result, not measured: only the own OnCompanyOpen subscriber ran.
    [Test]
    procedure OnlyOwnOnAfterInitialization_MainsResult()
    var
        Log: Codeunit "TO Log";
    begin
        if Log.Seen() <> 'OnCompanyOpen' then
            Error('events: %1', Log.Seen());
    end;
}
