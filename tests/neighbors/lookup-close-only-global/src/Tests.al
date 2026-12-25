// Runner PR 11348 (objects: Objects.al).

codeunit 53906 "NBG T01"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Host: TestPage "NBG Host On List";
        Work: Codeunit "NBG Work";
        Seen: Codeunit "NBG Seen";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBG Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_OnDatabaseInsertSetsTheLookedUpField()
    var
        Rel: Record "NBG Rel";
        HostRow: Record "NBG Host On";
    begin
        Seen.Take();
        Rel.DeleteAll();
        Rel."No." := 'R1';
        Rel.Insert(false);
        HostRow."No." := 'X1';
        HostRow.Insert(false);
        HostRow.Delete(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host.Ref.Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var List: TestPage "NBG Look")
    begin
        Seen.Mark(true);
        Work.Raise();
        List.Close();
    end;
}

codeunit 53907 "NBG T02"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Host: TestPage "NBG Host Off List";
        Work: Codeunit "NBG Work";
        Seen: Codeunit "NBG Seen";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBG Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_TriggerSetupNotAskedYet()
    var
        Rel: Record "NBG Rel";
        HostRow: Record "NBG Host Off";
    begin
        Seen.Take();
        Rel.DeleteAll();
        Rel."No." := 'R1';
        Rel.Insert(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host.Ref.Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var List: TestPage "NBG Look")
    begin
        Seen.Mark(true);
        Work.Raise();
        List.Close();
    end;
}

codeunit 53908 "NBG T03"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Host: TestPage "NBG Host Off List";
        Work: Codeunit "NBG Work";
        Seen: Codeunit "NBG Seen";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBG Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_TriggerSetupAskedAndOff()
    var
        Rel: Record "NBG Rel";
        HostRow: Record "NBG Host Off";
    begin
        Seen.Take();
        Rel.DeleteAll();
        Rel."No." := 'R1';
        Rel.Insert(false);
        HostRow."No." := 'X1';
        HostRow.Insert(false);
        HostRow.Delete(false);
        Host.OpenEdit();
        Host."No.".SetValue('N1');
        BindSubscription(this);
        Host.Ref.Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var List: TestPage "NBG Look")
    begin
        Seen.Mark(true);
        Work.Raise();
        List.Close();
    end;
}

codeunit 53909 "NBG T04"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;

    var
        Host: TestPage "NBG Host On List";
        Work: Codeunit "NBG Work";
        Seen: Codeunit "NBG Seen";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBG Work", 'OnWork', '', false, false)]
    local procedure OnWorkSubscriber()
    begin
        Host.Note.SetValue('t');
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Callee_StoredRowWithDatabaseTriggers()
    var
        Rel: Record "NBG Rel";
        HostRow: Record "NBG Host On";
    begin
        Seen.Take();
        Rel.DeleteAll();
        Rel."No." := 'R1';
        Rel.Insert(false);
        HostRow."No." := 'H1';
        HostRow.Insert(false);
        Host.OpenEdit();
        Host.GoToKey('H1');
        BindSubscription(this);
        Host.Ref.Lookup();
        if not Seen.Take() then
            Error('the lookup page did not open');
    end;

    [ModalPageHandler]
    procedure Handle(var List: TestPage "NBG Look")
    begin
        Seen.Mark(true);
        Work.Raise();
        List.Close();
    end;
}
