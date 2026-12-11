// The shapes next to the Card cells of the probe (al-runner issue 10256): each sets up the measured shape (the test filters
// the part and calls First, the host's action refills the part, the test sets its filter again) and changes one fact the cell
// reads, among them a write to the held row before the action that no cell made. No cell measured them, so main and the head
// refuse them alike.
codeunit 79078 "LT PFU Neighbors"
{
    Subtype = Test;

    local procedure Open(var Card: TestPage "LT PFU Card")
    var
        Host: Record "LT PFU Host";
        Line: Record "LT PFU Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
        Card.OpenEdit();
        Card.GoToRecord(Host);
    end;

    local procedure Refilled(var Card: TestPage "LT PFU Card")
    begin
        Open(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
    end;

    [Test]
    procedure NextAfterFirst()
    var
        Card: TestPage "LT PFU Card";
    begin
        Refilled(Card);
        Card.Lines.First();
        Card.Lines.Next();
    end;

    [Test]
    procedure LastAfterTheFilter()
    var
        Card: TestPage "LT PFU Card";
    begin
        Refilled(Card);
        Card.Lines.Last();
    end;

    [Test]
    procedure ValueOfLineNoAfterFirst()
    var
        Card: TestPage "LT PFU Card";
    begin
        Refilled(Card);
        Card.Lines.First();
        Card.Lines."Line No.".Value();
    end;

    [Test]
    procedure ValueBeforeFirst()
    var
        Card: TestPage "LT PFU Card";
    begin
        Refilled(Card);
        Card.Lines."Component No.".Value();
    end;

    [Test]
    procedure FilterOnLineNo()
    var
        Card: TestPage "LT PFU Card";
    begin
        Open(Card);
        Card.Lines.Filter.SetFilter("Line No.", '20000');
        Card.Lines.First();
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Line No.", '20000');
        Card.Lines.First();
    end;

    [Test]
    procedure FilterAsAPattern()
    var
        Card: TestPage "LT PFU Card";
    begin
        Open(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SAD*');
        Card.Lines.First();
    end;

    [Test]
    procedure TestFilterOnItemNoToo()
    var
        Card: TestPage "LT PFU Card";
    begin
        Refilled(Card);
        Card.Lines.Filter.SetFilter("Item No.", 'KIT');
        Card.Lines.First();
    end;

    [Test]
    procedure HostReadBetweenFilterAndFirst()
    var
        Card: TestPage "LT PFU Card";
    begin
        Refilled(Card);
        Card."No.".Value();
        Card.Lines.First();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure HostRunByPageRun()
    var
        Host: Record "LT PFU Host";
        Line: Record "LT PFU Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
        Page.Run(Page::"LT PFU Card", Host);
    end;

    local procedure WrittenThenRefilled(var Card: TestPage "LT PFU Card"; Value: Text)
    begin
        Open(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.Lines."Component No.".SetValue(Value);
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure WriteKeepsTheRowInTheFilter()
    var
        Card: TestPage "LT PFU Card";
    begin
        WrittenThenRefilled(Card, 'SADDLE');
    end;

    [Test]
    procedure WriteOfALowercaseCode()
    var
        Card: TestPage "LT PFU Card";
    begin
        WrittenThenRefilled(Card, 'seat');
    end;

    [Test]
    procedure WriteOnLineNo()
    var
        Card: TestPage "LT PFU Card";
    begin
        Open(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.Lines."Line No.".SetValue(30000);
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure TwoWrites()
    var
        Card: TestPage "LT PFU Card";
    begin
        Open(Card);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.Lines."Component No.".SetValue('SEAT');
        Card.Lines."Component No.".SetValue('BELL');
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure WriteOnTheRoundCard()
    var
        Host: Record "LT PFU Host";
        RoundLine: Record "LT PFU Round Line";
        Card: TestPage "LT PFU Round Card";
    begin
        Host.DeleteAll();
        RoundLine.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.Lines."Component No.".SetValue('SEAT');
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure SelectedSetToFalse()
    var
        Host: Record "LT PFU Host";
        SelectLine: Record "LT PFU Select Line";
        Card: TestPage "LT PFU Select Card";
    begin
        Host.DeleteAll();
        SelectLine.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.Lines.Selected.SetValue(false);
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [Test]
    procedure SelectCardWithoutAWrite()
    var
        Host: Record "LT PFU Host";
        SelectLine: Record "LT PFU Select Line";
        Card: TestPage "LT PFU Select Card";
    begin
        Host.DeleteAll();
        SelectLine.DeleteAll();
        Host."No." := 'KIT';
        Host.Insert();
        Card.OpenEdit();
        Card.GoToRecord(Host);
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;

    [PageHandler]
    procedure CardHandler(var Card: TestPage "LT PFU Card")
    begin
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
        Card.UpdateLines.Invoke();
        Card.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Card.Lines.First();
    end;
}
