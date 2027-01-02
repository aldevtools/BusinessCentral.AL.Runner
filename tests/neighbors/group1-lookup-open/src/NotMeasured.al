// Opens that no BC cell measured, after the same call of another record variable: main does not run them, and the head must not
// either. A test that runs ends in an error that holds its result, so that the comparison shows any change.
codeunit 50113 "FGP Not Measured After"
{
    Subtype = Test;

    trigger OnRun()
    begin
        Cells.OtherVariableReads();
    end;

    // The page is handed a record without a group 1 filter; another variable holds the key filter of the table.
    [Test]
    [HandlerFunctions('CardCancel')]
    procedure CardOverSetOfAnotherVariable()
    var
        Setter: Record "FGP Hdr";
        Hdr: Record "FGP Hdr";
    begin
        Setter.FilterGroup(1);
        Setter.SetRange("No.", 'ORD-Y');
        Hdr.SetRange("No.", 'ORD-X');
        Log.Start();
        if Page.RunModal(Page::"FGP Card", Hdr) = Action::LookupCancel then;
        Setter.SetRange("No.");
        Error('GOT %1', Log.Value());
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure ListOverSetOfAnotherVariable()
    var
        Setter: Record "FGP Hdr";
        Hdr: Record "FGP Hdr";
    begin
        Setter.FilterGroup(1);
        Setter.SetRange("No.", 'ORD-Y');
        Hdr.SetRange("No.", 'ORD-X');
        Log.Start();
        if Page.RunModal(Page::"FGP List", Hdr) = Action::LookupCancel then;
        Setter.SetRange("No.");
        Error('GOT %1', Log.Value());
    end;

    // A group 1 filter that is a range of two values.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure RangeInGroup1()
    var
        Hdr: Record "FGP Hdr";
    begin
        Hdr.FilterGroup(1);
        Hdr.SetRange("No.", 'ORD-X', 'ORD-Y');
        Hdr.FilterGroup(0);
        Log.Start();
        if Page.RunModal(Page::"FGP List", Hdr) = Action::LookupCancel then;
        Hdr.FilterGroup(1);
        Hdr.SetRange("No.");
        Error('GOT %1', Log.Value());
    end;

    // A temporary record handed with the key filter in group 1.
    [Test]
    [HandlerFunctions('ListCancel')]
    procedure TemporaryRecord()
    var
        TempHdr: Record "FGP Hdr" temporary;
    begin
        TempHdr.FilterGroup(1);
        TempHdr.SetRange("No.", 'ORD-X');
        TempHdr.FilterGroup(0);
        Log.Start();
        if Page.RunModal(Page::"FGP List", TempHdr) = Action::LookupCancel then;
        TempHdr.FilterGroup(1);
        TempHdr.SetRange("No.");
        Error('GOT %1', Log.Value());
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "FGP List")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CardCancel(var P: TestPage "FGP Card")
    begin
        Log.Add(StrSubstNo('H(%1/%2,%3)', P."Doc Type".Value, P."No.".Value, P.First()));
        P.Cancel().Invoke();
    end;

    var
        Cells: Codeunit "FGP Cells";
        Log: Codeunit "FGP Log";
}
