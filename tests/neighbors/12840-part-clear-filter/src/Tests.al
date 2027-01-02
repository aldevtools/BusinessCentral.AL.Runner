codeunit 50101 "NB Tests"
{
    Subtype = Test;

    [Test]
    procedure ServedCard()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.First();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ServedDocument()
    var
        Host: TestPage "NB View Document";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.First();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure DocumentPartWithoutView()
    var
        Host: TestPage "NB Document";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.First();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ServedFieldReadBetween()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.First();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' read ' + Host.Lines."Component No.".Value();
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ServedMoveBetween()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.First();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Host.Lines.Next();
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ListPlusHost()
    var
        Host: TestPage "NB ListPlus";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure HostWithSourceTable()
    var
        Head: Record "NB Head";
        Host: TestPage "NB Source Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Head.Init();
        Head.Code := 'H';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure LinkedPart()
    var
        Head: Record "NB Head";
        Host: TestPage "NB Linked Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Head.Init();
        Head.Code := 'H';
        Head.Insert();
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure TwoParts()
    var
        Host: TestPage "NB Two Parts";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure HostWithTrigger()
    var
        Host: TestPage "NB Trigger Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure PartWithoutFindTriggers()
    var
        Host: TestPage "NB Plain Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ControlWithOnValidate()
    var
        Host: TestPage "NB Validate Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure OpenedForView()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure PageItself()
    var
        Host: TestPage "NB Part";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.First()) + ' ' + Host."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure OtherKey()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure Descending()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.Ascending(false);
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure FilterLeavesNoRow()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", 'NONE');
        Seen += ' first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure FilterKeepsRow()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Next();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL|WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ClearWithoutFilter()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Next();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen := 'cleared ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ViewFirstFilterKeepsRow()
    var
        Host: TestPage "NB View Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Next();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL|WASHER');
        Seen += ' filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ViewNextBeforeFilter()
    var
        Host: TestPage "NB View Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Next();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen += ' filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First());
        Seen += ' row ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ViewSecondFieldFilter()
    var
        Host: TestPage "NB View Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Host.Lines.Filter.SetFilter(Selected, 'No');
        Seen += ' second ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure CodeFilterPart()
    var
        Host: TestPage "NB Code Filter Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen += ' filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First());
        Seen += ' row ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure FindOnlyPart()
    var
        Host: TestPage "NB FindOnly Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen += ' filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First());
        Seen += ' row ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure PartControlNotEditable()
    var
        Host: TestPage "NB ReadOnly Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen += ' filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' first ' + Format(Host.Lines.First());
        Seen += ' row ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ChangedFilterOnPartWithoutView()
    var
        Host: TestPage "NB Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen += ' filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL|WASHER');
        Seen += ' changed ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ViewChangedFilterKeepsRow()
    var
        Host: TestPage "NB View Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Host.Lines.First();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL|WASHER');
        Seen += ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ViewClearAfterUnservedFilter()
    var
        Host: TestPage "NB View Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Next();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL|WASHER');
        Host.Lines.First();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure ViewPageItself()
    var
        Host: TestPage "NB View Part";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.First();
        Log.Take();
        Host.Filter.SetFilter("Component No.", '');
        Seen += ' cleared ' + Host."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure FindOnlyFirstBetween()
    var
        Host: TestPage "NB FindOnly Card";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Seen := 'filtered ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Host.Lines.First();
        Log.Take();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Seen += ' cleared ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure FirstAfterNoOpBooleanFilter()
    var
        Host: TestPage "NB View Document";
        Log: Codeunit "NB Log";
        Seen: Text;
    begin
        Host.OpenEdit();
        Host.Lines.Filter.SetFilter("Component No.", 'WASHER');
        Host.Lines.Filter.SetFilter(Selected, 'true');
        Log.Take();
        Seen := 'first ' + Format(Host.Lines.First()) + ' ' + Host.Lines."Component No.".Value() + ' [' + Log.Take() + ']';
        Error(Seen);
    end;

    [Test]
    procedure Anchor()
    begin
    end;
}
