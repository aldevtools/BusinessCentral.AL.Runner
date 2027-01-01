codeunit 50900 "NFF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Add(No: Integer; Dim: Code[10]; Note: Text[10]; Amount: Integer)
    var
        E: Record "NFF Entry";
    begin
        E."No." := No;
        E.Dim := Dim;
        E.Note := Note;
        E.Amount := Amount;
        E.Insert();
    end;

    local procedure Seed(var H: Record "NFF Host")
    var
        E: Record "NFF Entry";
        Old: Record "NFF Host";
    begin
        E.DeleteAll();
        Old.DeleteAll();
        Add(1, 'D1', 'N1', 1);
        Add(2, 'D2', 'N2', 10);
        Add(3, '', '', 100);
        H.Id := 'H';
        H.Dim := 'D1';
        H.Insert();
    end;

    // Each test states what main answers; a test that differs has a line in differences.tsv.
    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got {%1}', Actual);
    end;

    [Test]
    procedure CardPart_HostFilter()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Card";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        P.Trap();
        Page.Run(Page::"NFF Card", H);
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure CardPart_NoHostFilter()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Card";
    begin
        Seed(H);
        P.Trap();
        Page.Run(Page::"NFF Card", H);
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure ListPart_HostFilter()
    var
        H: Record "NFF Host";
        P: TestPage "NFF List Card";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D2');
        P.Trap();
        Page.Run(Page::"NFF List Card", H);
        Check(P.Part.Total.Value(), '100');
    end;

    [Test]
    procedure TwoFilterGroups()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Card";
    begin
        Seed(H);
        H.SetFilter("Dim Filter", 'D1|D2');
        H.FilterGroup(2);
        H.SetFilter("Dim Filter", 'D2|D1');
        H.FilterGroup(0);
        P.Trap();
        Page.Run(Page::"NFF Card", H);
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure TextFlowFilter()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Text Card";
    begin
        Seed(H);
        H.SetRange("Note Filter", 'N1');
        P.Trap();
        Page.Run(Page::"NFF Text Card", H);
        Check(P.Part.NoteTotal.Value() + '|' + P.Part.Filters.Value(), '100|Id: H, Note Filter: ''''');
    end;

    [Test]
    procedure PartFieldOfAnotherLength()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Length Card";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        P.Trap();
        Page.Run(Page::"NFF Length Card", H);
        Check(P.Part.LongTotal.Value() + '|' + P.Part.Filters.Value(), '100|Id: H, Long Filter: ''''');
    end;

    [Test]
    procedure PartFieldNormal()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Target Card";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        P.Trap();
        Page.Run(Page::"NFF Target Card", H);
        Check(P.Part.Id.Value() + '|' + P.Part.Filters.Value(), '|Dim: ''''');
    end;

    [Test]
    procedure WholeFilterEntry()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Whole Card";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        P.Trap();
        Page.Run(Page::"NFF Whole Card", H);
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '1|Id: H, Dim Filter: D1');
    end;

    [Test]
    procedure NormalHostField()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Normal Card";
    begin
        Seed(H);
        P.Trap();
        Page.Run(Page::"NFF Normal Card", H);
        Check(P.Part.Id.Value() + '|' + P.Part.Filters.Value(), 'H|Dim: D1');
    end;

    [Test]
    procedure ProviderLink()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Provider Card";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        P.Trap();
        Page.Run(Page::"NFF Provider Card", H);
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure HostWithoutRow()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Card";
    begin
        Seed(H);
        H.Delete();
        P.OpenView();
        P.Filter.SetFilter("Dim Filter", 'D1');
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '|Id: '''', Dim Filter: ''''');
    end;

    [Test]
    procedure HostUnsavedNewRow()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Card";
    begin
        Seed(H);
        P.OpenNew();
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '|Id: '''', Dim Filter: ''''');
    end;

    [Test]
    procedure HostFilterRemovedByAction()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Action Card";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        P.Trap();
        Page.Run(Page::"NFF Action Card", H);
        P.ClearDim.Invoke();
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure HostGroupMinusOne()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Action Card";
    begin
        Seed(H);
        P.Trap();
        Page.Run(Page::"NFF Action Card", H);
        P.CrossDim.Invoke();
        Check(P.Part.Total.Value() + '|' + P.Part.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure FindList_HostMovesEq()
    begin
        HostMoves('=D1');
    end;

    [Test]
    procedure FindList_HostMovesOr()
    begin
        HostMoves('D1|D2');
    end;

    [Test]
    procedure FindList_HostMovesRange()
    begin
        HostMoves('D1..D2');
    end;

    // A wildcard text written as a literal value: the text of such a filter is not pinned, the filter is the same one.
    [Test]
    procedure FindList_HostMovesEqualWildcard()
    begin
        HostMoves('=D*1');
    end;

    [Test]
    procedure FindList_HostMovesGreaterWildcard()
    begin
        HostMoves('>D*1');
    end;

    // "@" alone.
    [Test]
    procedure FindList_HostMovesAtSign()
    begin
        HostMoves('@');
    end;

    [Test]
    procedure FindList_HostMovesWildcardInOr()
    begin
        HostMoves('=D*1|D2');
    end;

    // An action of a part without rows reads the key field of its link. The host has no filter on "Dim Filter": Rec
    // holds the same value as on main.
    [Test]
    procedure EmptyPart_NoHostFilter()
    var
        H: Record "NFF Host";
        P: TestPage "NFF Empty Card";
    begin
        Seed(H);
        P.Trap();
        Page.Run(Page::"NFF Empty Card", H);
        asserterror P.Part.ReadRec.Invoke();
        Check(GetLastErrorText(), '{H}');
    end;

    local procedure HostMoves(Filter: Text)
    var
        H: Record "NFF Host";
        P: TestPage "NFF Find Card";
        Log: Codeunit "NFF Log";
    begin
        Seed(H);
        H.Id := 'I';
        H.Insert();
        H.Get('H');
        H.SetFilter("Dim Filter", Filter);
        P.Trap();
        Page.Run(Page::"NFF Find Card", H);
        P.Rows.Last();
        Log.Reset();
        P.Next();
        Check(Format(Log.Get()) + ':' + P.Rows.Id.Value(), '0:I');
    end;
}
