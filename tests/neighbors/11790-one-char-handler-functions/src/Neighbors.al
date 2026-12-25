// al-runner issue 11790: AL0133 is only for a [HandlerFunctions] argument of one character. These stay compiled.
codeunit 78620 "OCH Publisher"
{
    [IntegrationEvent(false, false)]
    procedure E()
    begin
    end;
}

codeunit 78621 "OCH Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"OCH Publisher", 'E', '', false, false)]
    local procedure OneCharacterEventName()
    begin
        Error('subscriber ran');
    end;
}

codeunit 78622 "OCH Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Mm')]
    procedure TwoCharacterName()
    begin
        Message('x');
    end;

    [Test]
    [HandlerFunctions('M,Cf')]
    procedure OneCharacterNameInAList()
    begin
        Message('x');
        if not Confirm('y') then
            Error('not confirmed');
    end;

    [Test]
    [HandlerFunctions(@'Mm')]
    procedure VerbatimTwoCharacterName()
    begin
        Message('x');
    end;

    [Test]
    procedure OneCharacterEventSubscriber()
    var
        Publisher: Codeunit "OCH Publisher";
    begin
        asserterror Publisher.E();
        if GetLastErrorText() <> 'subscriber ran' then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure OneCharacterObsoleteReason()
    begin
        Obsoleted();
    end;

    [Obsolete('M')]
    local procedure Obsoleted()
    begin
    end;

    // alc rejects the next three shapes and the two objects below; no corpus case holds them, so they stay compiled.
    [HandlerFunctions('M')]
    local procedure LocalRoutine()
    begin
    end;

    [MessageHandler]
    procedure M(Message: Text[1024])
    begin
    end;

    [MessageHandler]
    procedure Mm(Message: Text[1024])
    begin
    end;

    [ConfirmHandler]
    procedure Cf(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;
}

codeunit 78623 "OCH Not A Test Codeunit"
{
    [HandlerFunctions('M')]
    procedure P()
    begin
    end;
}

table 78624 "OCH Table"
{
    fields
    {
        field(1; K; Integer) { }
    }

    [HandlerFunctions('M')]
    procedure P()
    begin
    end;
}
