// The shapes next to the cells this change serves: each changes one fact a gate reads (the route, the call between the host
// step and the read, the page, the row the host stands on, the field whose save drops a renamed part row). No cell measured
// them, so main and the head answer them alike.
codeunit 79850 "PSR Read Neighbors"
{
    Subtype = Test;

    local procedure Initialize()
    var
        Host: Record "LT PFU Host";
        RoundLine: Record "LT PFU Round Line";
    begin
        Host.DeleteAll();
        RoundLine.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
    end;

    local procedure Filtered(var Card: TestPage "LT PFU Round Card")
    var
        Host: Record "LT PFU Host";
    begin
        Host.Get('KIT');
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure OpenView_ReadRightAfterAction()
    var
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Card.OpenView();
        Filtered(Card);
        Card.UpdateLines.Invoke();
        Error('%1', Card.Lines."Component No.".Value());
    end;

    [Test]
    procedure FirstAfterAction_ThenRead()
    var
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Card.OpenEdit();
        Filtered(Card);
        Card.UpdateLines.Invoke();
        Card.Lines.First();
        Error('%1', Card.Lines."Component No.".Value());
    end;

    [Test]
    procedure NoFirstBeforeAction_ReadAfter()
    var
        Host: Record "LT PFU Host";
        Card: TestPage "LT PFU Round Card";
    begin
        Initialize();
        Host.Get('KIT');
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.UpdateLines.Invoke();
        Error('%1', Card.Lines."Component No.".Value());
    end;
}

codeunit 79851 "PSR Move Neighbors"
{
    Subtype = Test;

    local procedure Initialize()
    var
        Host: Record "NKV Host";
        Line: Record "NKV Row";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Add('I1');
        Add('I2');
        Add('I3');
        // GoToRecord onto the second row of two is the measured cell; a third row keeps main's refusal.
    end;

    local procedure Add(No: Code[20])
    var
        Host: Record "NKV Host";
    begin
        Host."No." := No;
        Host.Insert();
    end;

    local procedure Again(No: Code[20])
    var
        Card: TestPage "NKV Card";
        HostPage: Page "NKV Card";
        Host: Record "NKV Host";
    begin
        Initialize();
        Host.Get('I1');
        HostPage.SetTableView(Host);
        HostPage.SetRecord(Host);
        Card.Trap();
        Clear(Host);
        HostPage.Run();
        Card.RequiredQty.SetValue(5);
        Host.Get(No);
        Card.GoToRecord(Host);
        Card.GoToRecord(Host);
        if Card.Lines.First() then
            Error(Card.Lines."Item No.".Value());
        Error('no row');
    end;

    [Test]
    procedure GoToRecordAgain_SecondOfThree()
    begin
        Again('I2');
    end;

    [Test]
    procedure GoToRecordAgain_ThirdOfThree()
    begin
        Again('I3');
    end;
}
