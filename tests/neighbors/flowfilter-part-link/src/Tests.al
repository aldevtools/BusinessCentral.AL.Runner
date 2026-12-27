codeunit 50900 "NFF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        P: TestPage "NFF Card";
        WholeP: TestPage "NFF Whole Card";
        NewP: TestPage "NFF New Card";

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

    local procedure Show(var H: Record "NFF Host")
    begin
        P.Trap();
        Page.Run(Page::"NFF Card", H);
    end;

    // Each test states what main answers; a test that differs has a line in differences.tsv.
    local procedure Check(Actual: Text; Expected: Text)
    begin
        P.Close();
        if Actual <> Expected then
            Error('got {%1}', Actual);
    end;

    [Test]
    procedure CardPart_HostFilter()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        Show(H);
        Check(P.Same.Total.Value() + '|' + P.Same.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure CardPart_NoHostFilter()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        Show(H);
        Check(P.Same.Total.Value() + '|' + P.Same.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure ListPart_HostFilter()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D2');
        Show(H);
        Check(P.Lines.Total.Value(), '100');
    end;

    [Test]
    procedure TwoFilterGroups()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.SetFilter("Dim Filter", 'D1|D2');
        H.FilterGroup(2);
        H.SetFilter("Dim Filter", 'D2|D1');
        H.FilterGroup(0);
        Show(H);
        Check(P.Same.Total.Value() + '|' + P.Same.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure TextFlowFilter()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.SetRange("Note Filter", 'N1');
        Show(H);
        Check(P.TextType.NoteTotal.Value() + '|' + P.TextType.Filters.Value(), '100|Id: H, Note Filter: ''''');
    end;

    [Test]
    procedure PartFieldOfAnotherLength()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        Show(H);
        Check(P.OtherLength.LongTotal.Value() + '|' + P.OtherLength.Filters.Value(), '100|Id: H, Long Filter: ''''');
    end;

    [Test]
    procedure PartFieldNormal()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        Show(H);
        Check(P.NormalTarget.Id.Value() + '|' + P.NormalTarget.Filters.Value(), '|Dim: ''''');
    end;

    [Test]
    procedure WholeFilterEntry()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        WholeP.Trap();
        Page.Run(Page::"NFF Whole Card", H);
        P.OpenView();
        Check(WholeP.Whole.Total.Value() + '|' + WholeP.Whole.Filters.Value(), '1|Id: H, Dim Filter: D1');
    end;

    [Test]
    procedure NormalHostField()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        Show(H);
        Check(P.Normal.Id.Value() + '|' + P.Normal.Filters.Value(), 'H|Dim: D1');
    end;

    [Test]
    procedure ProviderLink()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.SetRange("Dim Filter", 'D1');
        Show(H);
        Check(P.Provided.Total.Value() + '|' + P.Provided.Filters.Value(), '100|Id: H, Dim Filter: ''''');
    end;

    [Test]
    procedure HostWithoutRow()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        H.Delete();
        P.OpenView();
        P.Filter.SetFilter("Dim Filter", 'D1');
        Check(P.Same.Total.Value() + '|' + P.Same.Filters.Value(), '|Id: '''', Dim Filter: ''''');
    end;

    [Test]
    procedure HostUnsavedNewRow()
    var
        H: Record "NFF Host";
    begin
        Seed(H);
        P.OpenView();
        NewP.OpenNew();
        Check(NewP.Same.Total.Value() + '|' + NewP.Same.Filters.Value(), '|Id: '''', Dim Filter: ''''');
    end;
}
