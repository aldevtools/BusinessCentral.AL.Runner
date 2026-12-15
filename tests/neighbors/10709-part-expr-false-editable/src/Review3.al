// Review round 3 of al-runner PR 10732: a group of the host and a part's own rows as facts of their own. Each test asserts
// what BC gives (corpus PR 2161, pages/parts/PartEditableMatrix.al, the same on BC 27.5, 28.5 and 29.0) or, where no probe
// measures the cell, what main gives.

// The pinned layout inside a group that says Editable = false, on a host its own code locks.
page 50738 "NPX Head Card Group Locked"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(Locked)
            {
                Editable = false;
                part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            }
        }
    }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// The Tests-ERM Document with a part inside a group that says Enabled = false, and one inside a group whose Editable is an
// expression.
page 50739 "NPX Head Doc Grouped"
{
    PageType = Document;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(Off)
            {
                Enabled = false;
                part(ActLines; "NPX Lines Act") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            }
            group(ByCode)
            {
                Editable = not LinesFlag;
                part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

codeunit 50719 "NPX Review 3"
{
    Subtype = Test;

    local procedure Check(Got: Boolean; Want: Boolean; What: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    local procedure Seed(Lines: Integer)
    var
        Line: Record "NPX Line";
        Head: Record "NPX Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        if Lines > 0 then begin
            Line."No." := 'L1';
            Line.Head := 'H1';
            Line.Insert();
        end;
    end;

    // The served cells first: a test that runs after a refused one in the same codeunit is flagged ran-after-refused-step.
    // HIGH 2: an action of the part under a group that says Enabled = false on the pinned layout (GrpEnOff_Action Mark: Yes).
    [Test]
    procedure GroupEnabledFalse_Action()
    var
        TP: TestPage "NPX Head Card Group";
    begin
        Seed(1);
        TP.OpenEdit();
        Check(TP.ActLines.Mark.Enabled(), true, 'Enabled()');
    end;

    // HIGH 3: an unlinked ListPart whose table has a row, on a host on no row (Unlinked_HostOnNoRow EdVar: No).
    [Test]
    procedure Unlinked_HostOnNoRow_PartRow()
    var
        Head: Record "NPX Head";
        TP: TestPage "NPX Head Card Unlinked";
    begin
        Seed(1);
        Head.DeleteAll();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 1: a group that says Editable = false and CurrPage.Editable(false): no probe has both; as main (a false
    // expression is refused).
    [Test]
    procedure Group_LockedByCode()
    var
        TP: TestPage "NPX Head Card Group Locked";
    begin
        Seed(1);
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 1: a group that says Editable = false with three flips (the host on no row, OpenView, the Edit action): as main.
    [Test]
    procedure Group_ThreeFlips()
    var
        Head: Record "NPX Head";
        TP: TestPage "NPX Head Card Group";
    begin
        Seed(1);
        Head.DeleteAll();
        TP.OpenView();
        TP.Edit().Invoke();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 2: an action of the part under a group that says Enabled = false on a Document: no probe has it; as main.
    [Test]
    procedure Document_GroupEnabledFalse_Action()
    var
        TP: TestPage "NPX Head Doc Grouped";
    begin
        Seed(1);
        TP.OpenEdit();
        Check(TP.ActLines.Mark.Enabled(), true, 'Enabled()');
    end;

    // HIGH 2: a group whose Editable is an expression that comes out true: no probe has it; as main.
    [Test]
    procedure Document_GroupExpression()
    var
        TP: TestPage "NPX Head Doc Grouped";
    begin
        Seed(1);
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 3: an unlinked ListPart with no row in its table, on a host on no row: two facts no probe has together; as main.
    [Test]
    procedure Unlinked_HostOnNoRow_PartEmpty()
    var
        Head: Record "NPX Head";
        TP: TestPage "NPX Head Card Unlinked";
    begin
        Seed(0);
        Head.DeleteAll();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // Round 4, HIGH 1: a group that says a literal true beside a literal false, on one group or on a group around it, read
    // with Enabled() of a field, Enabled() of an action and Editable() of a field: no probe has both on one chain; as main.
    [Test]
    procedure Group_TrueBesideFalse_FieldEnabled()
    var
        TP: TestPage "NPX Head Card Group";
    begin
        Seed(1);
        TP.OpenEdit();
        Check(TP.MixLines.Quantity.Enabled(), false, 'Enabled()');
    end;

    [Test]
    procedure Group_TrueBesideFalse_Action()
    var
        TP: TestPage "NPX Head Card Group";
    begin
        Seed(1);
        TP.OpenEdit();
        Check(TP.MixLines.Mark.Enabled(), true, 'Enabled()');
    end;

    [Test]
    procedure Group_TrueAroundFalse_FieldEnabled()
    var
        TP: TestPage "NPX Head Card Group";
    begin
        Seed(1);
        TP.OpenEdit();
        Check(TP.NestLines.Quantity.Enabled(), false, 'Enabled()');
    end;

    [Test]
    procedure Group_FalseBesideTrue_FieldEditable()
    var
        TP: TestPage "NPX Head Card Group";
    begin
        Seed(1);
        TP.OpenEdit();
        Check(TP.RevLines.Quantity.Editable(), false, 'Editable()');
    end;
}
