// Neighbors of the pages without a SourceTable that Page.RunModal(Id) and Page.RunModal(Id, Rec) open (corpus
// tests/al-language/events/page-events/NoSourceListLookupRecord.al, codeunit 97829). The List with Editable unset or false
// refuses a database record of a table (TableIdMismatch); every other page without a source keeps main's answer.
table 97950 "NB NS Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 97951 "NB NS List False"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } }
    var Txt: Text;
}

page 97952 "NB NS List True"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = true;
    layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } }
    var Txt: Text;
}

page 97953 "NB NS Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } }
    var Txt: Text;
}

page 97954 "NB NS Worksheet"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } }
    var Txt: Text;
}

page 97955 "NB NS List Source"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "NB NS Row";
    layout { area(Content) { field(IdF; Rec.Id) { ApplicationArea = All; } } }
}

table 97956 "NB NS Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 97957 "NB NS Tests"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure HandleListFalse(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HandleListTrue(var P: TestPage "NB NS List True")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HandleCard(var P: TestPage "NB NS Card")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HandleWorksheet(var P: TestPage "NB NS Worksheet")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HandleListSource(var P: TestPage "NB NS List Source")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [TryFunction]
    local procedure TryModal(PageId: Integer; var Other: Record "NB NS Other")
    begin
        Page.RunModal(PageId, Other);
    end;

    [TryFunction]
    local procedure TryModalField(PageId: Integer; var Other: Record "NB NS Other")
    begin
        Page.RunModal(PageId, Other, Other.FieldNo(Id));
    end;

    local procedure Mismatch()
    begin
        if GetLastErrorCode() <> 'TableIdMismatch' then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
        if Opened <> 0 then
            Error('opened %1', Opened);
    end;

    [Test]
    procedure ListFalse_RunModalIdRec_OtherTable_Refused()
    var
        Other: Record "NB NS Other";
    begin
        Opened := 0;
        asserterror Page.RunModal(Page::"NB NS List False", Other);
        Mismatch();
    end;

    [Test]
    [HandlerFunctions('HandleListFalse')]
    procedure ListFalse_RunModalIdRec_TemporaryRecord_KeepsMain()
    var
        Other: Record "NB NS Other" temporary;
        Ran: Boolean;
    begin
        Opened := 0;
        Ran := TryModal(Page::"NB NS List False", Other);
    end;

    [Test]
    [HandlerFunctions('HandleListFalse')]
    procedure ListFalse_RunModalIdRecField_KeepsMain()
    var
        Other: Record "NB NS Other";
        Ran: Boolean;
    begin
        Opened := 0;
        Ran := TryModalField(Page::"NB NS List False", Other);
    end;

    [Test]
    procedure ListFalse_RunIdRec_OtherTable_Refused()
    var
        Other: Record "NB NS Other";
    begin
        Opened := 0;
        asserterror Page.Run(Page::"NB NS List False", Other);
        Mismatch();
    end;

    [Test]
    [HandlerFunctions('HandleListTrue')]
    procedure ListTrue_RunModalIdRec_OtherTable_KeepsMain()
    var
        Other: Record "NB NS Other";
        Ran: Boolean;
    begin
        Opened := 0;
        Ran := TryModal(Page::"NB NS List True", Other);
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Card_RunModalIdRec_OtherTable_KeepsMain()
    var
        Other: Record "NB NS Other";
        Ran: Boolean;
    begin
        Opened := 0;
        Ran := TryModal(Page::"NB NS Card", Other);
    end;

    [Test]
    [HandlerFunctions('HandleWorksheet')]
    procedure Worksheet_RunModalIdRec_OtherTable_KeepsMain()
    var
        Other: Record "NB NS Other";
        Ran: Boolean;
    begin
        Opened := 0;
        Ran := TryModal(Page::"NB NS Worksheet", Other);
    end;

    [Test]
    procedure ListWithSource_RunModalIdRec_OtherTable_Refused()
    var
        Other: Record "NB NS Other";
    begin
        Opened := 0;
        asserterror Page.RunModal(Page::"NB NS List Source", Other);
        Mismatch();
    end;
}

// A codeunit of its own: a panic stops the rest of the codeunit it happens in (main), so the neighbors above stay comparable.
codeunit 97958 "NB NS Panic Tests"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure HandleListFalse(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('HandleListFalse')]
    procedure ListFalse_RunModalId_ResultUsed_Opens()
    var
        Act: Action;
    begin
        Opened := 0;
        Act := Page.RunModal(Page::"NB NS List False");
        if (Opened <> 1) or (Act <> Act::LookupOK) then
            Error('opened %1', Opened);
    end;
}
