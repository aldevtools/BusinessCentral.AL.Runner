// One fact flipped per test from the reporter's Card or from the pinned shape (al-vm pages/part_field_gate.rs). Each test
// asserts what BC gives (corpus PR 2143 and pages/parts/BePartEditableExpr.al) where a cell measures it; a shape no cell
// measures keeps main's answer (a refusal, or main's flagged answer).
// The shapes head serves by the rule: a cell of corpus PR 2143 or of BePartEditableExpr.al measures each.
codeunit 50714 "NPX Served"
{
    Subtype = Test;

    local procedure Check(Got: Boolean; Want: Boolean; What: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    local procedure Seed()
    var
        Line: Record "NPX Line";
        Head: Record "NPX Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Flag := true;
        Head.Insert();
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Insert();
        Line."No." := 'L2';
        Line.Head := 'H2';
        Line.Insert();
    end;

    [Test]
    procedure Card_False_EnabledIsOwn()
    var
        TP: TestPage "NPX Card";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Enabled(), true, 'Enabled()');
    end;

    [Test]
    procedure EnabledLiteral_EnabledIsNo()
    var
        TP: TestPage "NPX Card En Lit";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Enabled(), false, 'Enabled()');
    end;

    [Test]
    procedure EnabledLiteral_EditableIsOwn()
    var
        TP: TestPage "NPX Card En Lit";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), true, 'Editable()');
    end;

    [Test]
    procedure EditableLiteral_EnabledIsOwn()
    var
        TP: TestPage "NPX Card Ed Lit";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Enabled(), true, 'Enabled()');
    end;

    [Test]
    procedure Document_False()
    var
        TP: TestPage "NPX Doc";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    [Test]
    procedure CardPart_False()
    var
        TP: TestPage "NPX Card CardPart";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    [Test]
    procedure Pinned_FlagFalse()
    var
        TP: TestPage "NPX Head Card";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    [Test]
    procedure Pinned_FlagTrue()
    var
        TP: TestPage "NPX Head Card";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H2');
        Check(TP.Lines.Quantity.Editable(), true, 'Editable()');
    end;

    // OpenView behind a false Editable expression (corpus PR 2143 Card_OpenView `open` No).
    [Test]
    procedure OpenView_False()
    var
        TP: TestPage "NPX Card";
    begin
        Seed();
        TP.OpenView();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;
}

// The shapes no cell measures: head keeps main's answer (a refusal, or the flagged answer of part-field-under-true-part-expression).
codeunit 50715 "NPX Kept"
{
    Subtype = Test;

    local procedure Check(Got: Boolean; Want: Boolean; What: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    local procedure Seed()
    var
        Line: Record "NPX Line";
        Head: Record "NPX Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Flag := true;
        Head.Insert();
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Insert();
        Line."No." := 'L2';
        Line.Head := 'H2';
        Line.Insert();
    end;

    [Test]
    procedure ListPlus_False()
    var
        TP: TestPage "NPX ListPlus";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    [Test]
    procedure ListPlus_True()
    var
        TP: TestPage "NPX ListPlus";
    begin
        Seed();
        TP.OpenEdit();
        TP.ReasonField.SetValue('Winter break');
        Check(TP.Lines.Quantity.Editable(), true, 'Editable()');
    end;

    [Test]
    procedure SubPageView_False()
    var
        TP: TestPage "NPX Head Card View";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    [Test]
    procedure ConstLink_False()
    var
        TP: TestPage "NPX Head Card Const";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // A trapped Page.Run: no host the test opened with its own OpenEdit or OpenView; main's answer (refused while false).
    [Test]
    procedure Trapped_False()
    var
        TP: TestPage "NPX Card";
        Run: Codeunit "NPX Run";
    begin
        Seed();
        TP.Trap();
        Run.RunCard();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // OpenView behind a true Editable expression: BC answers Yes (corpus PR 2143 OnOpen_OpenView); head refuses, main answered No.
    [Test]
    procedure OpenView_True()
    var
        TP: TestPage "NPX Card OnOpen";
    begin
        Seed();
        TP.OpenView();
        Check(TP.Lines.Quantity.Editable(), true, 'Editable()');
    end;
}

// The shapes main already answered without a refusal, kept apart so no refused test runs before them.
codeunit 50716 "NPX Main Clean"
{
    Subtype = Test;

    local procedure Check(Got: Boolean; Want: Boolean; What: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    local procedure Seed()
    var
        Line: Record "NPX Line";
        Head: Record "NPX Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Flag := true;
        Head.Insert();
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Insert();
        Line."No." := 'L2';
        Line.Head := 'H2';
        Line.Insert();
    end;

    [Test]
    procedure EditableLiteral_EditableIsNo()
    var
        TP: TestPage "NPX Card Ed Lit";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    [Test]
    procedure EditableTrueLiteral_EditableIsOwn()
    var
        TP: TestPage "NPX Card Ed True";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), true, 'Editable()');
    end;
}
