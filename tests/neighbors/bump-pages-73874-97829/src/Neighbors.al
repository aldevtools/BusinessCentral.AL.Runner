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

// Pages and tables for the shapes a panic of main stopped on (one codeunit per shape: a panic ends the codeunit on main).
page 97960 "NB NS List Unset"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } }
    var Txt: Text;
}

table 97961 "NB NS Lookup False"
{
    LookupPageId = "NB NS List False";
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97962 "NB NS Lookup Unset"
{
    LookupPageId = "NB NS List Unset";
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 97970 "NB NS C Temp Used"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Act := Page.RunModal(Page::"NB NS List False", Temp);
    end;
}

codeunit 97971 "NB NS C Temp Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Page.RunModal(Page::"NB NS List False", Temp);
    end;
}

codeunit 97972 "NB NS C Field Used"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Act := Page.RunModal(Page::"NB NS List False", Other, Other.FieldNo(Id));
    end;
}

codeunit 97973 "NB NS C RecRef False Used"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.GetTable(Other);
        V := RecRef;
        Act := Page.RunModal(Page::"NB NS List False", V);
    end;
}

codeunit 97974 "NB NS C RecRef False Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.GetTable(Other);
        V := RecRef;
        Page.RunModal(Page::"NB NS List False", V);
    end;
}

codeunit 97975 "NB NS C RecRef False Run"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.GetTable(Other);
        V := RecRef;
        Page.Run(Page::"NB NS List False", V);
    end;
}

codeunit 97976 "NB NS C RecRef Unset Used"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List Unset")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.GetTable(Other);
        V := RecRef;
        Act := Page.RunModal(Page::"NB NS List Unset", V);
    end;
}

codeunit 97978 "NB NS C Zero False Used"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Act := Page.RunModal(0, LookF);
    end;
}

codeunit 97979 "NB NS C Zero False Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Page.RunModal(0, LookF);
    end;
}

codeunit 97980 "NB NS C Zero False Run"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List False")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Page.Run(0, LookF);
    end;
}

codeunit 97981 "NB NS C Zero Unset Used"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List Unset")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Act := Page.RunModal(0, LookU);
    end;
}

codeunit 97982 "NB NS C Zero Unset Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS List Unset")
    begin
        Opened += 1;
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Page.RunModal(0, LookU);
    end;
}
