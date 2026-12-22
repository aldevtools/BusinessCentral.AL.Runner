// Neighbors of the pages without a SourceTable that Page.RunModal(Id) and Page.RunModal(Id, Rec) open (corpus
// tests/al-language/events/page-events/NoSourceListLookupRecord.al, codeunit 97829). The List with Editable unset or false
// refuses any record (TableIdMismatch), as does every page without a source in the cells of corpus branch
// probe-page-run-record-argument (c0a5162a22); every other page without a source keeps main's answer.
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
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.RunModal(Page::"NB NS List False", Other);
        Mismatch();
    end;

    [Test]
    procedure ListFalse_RunIdRec_OtherTable_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.Run(Page::"NB NS List False", Other);
        Mismatch();
    end;

    [Test]
    procedure ListFalse_VariantRecord_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        V := Other;
        asserterror Act := Page.RunModal(Page::"NB NS List False", V);
        Mismatch();
    end;

    [Test]
    procedure ListFalse_VariantTempRecord_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        V := Temp;
        asserterror Act := Page.RunModal(Page::"NB NS List False", V);
        Mismatch();
    end;

    [Test]
    procedure ListTrue_RunModalIdRec_OtherTable_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.RunModal(Page::"NB NS List True", Other);
        Mismatch();
    end;

    [Test]
    procedure ListTrue_TempRecord_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(Page::"NB NS List True", Temp);
        Mismatch();
    end;

    [Test]
    procedure Card_RunModalIdRec_OtherTable_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(Page::"NB NS Card", Other);
        Mismatch();
    end;

    [Test]
    procedure Card_RunIdRec_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.Run(Page::"NB NS Card", Other);
        Mismatch();
    end;

    [Test]
    procedure Worksheet_RunModalIdRec_OtherTable_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.RunModal(Page::"NB NS Worksheet", Other);
        Mismatch();
    end;

    [Test]
    procedure ListWithSource_RunModalIdRec_OtherTable_Refused()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.RunModal(Page::"NB NS List Source", Other);
        Mismatch();
    end;

    [Test]
    [HandlerFunctions('HandleListSource')]
    procedure ListWithSource_RunModalIdRec_OwnTable_Opens()
    var
        Row: Record "NB NS Row";
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        V := Row;
        Act := Page.RunModal(Page::"NB NS List Source", V);
        if Opened <> 1 then
            Error('opened %1', Opened);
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

page 97963 "NB NS Document"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(TxtF; Txt) { ApplicationArea = All; } } }
    var Txt: Text;
}

table 97964 "NB NS Lookup Card"
{
    LookupPageId = "NB NS Card";
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 97970 "NB NS C Temp Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(Page::"NB NS List False", Temp);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97971 "NB NS C Temp Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.RunModal(Page::"NB NS List False", Temp);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97972 "NB NS C Field Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(Page::"NB NS List False", Other, Other.FieldNo(Id));
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97973 "NB NS C Temp Field Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(Page::"NB NS List False", Temp, Temp.Id);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97974 "NB NS C RecRef False Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.GetTable(Other);
        V := RecRef;
        asserterror Act := Page.RunModal(Page::"NB NS List False", V);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97975 "NB NS C RecRef False Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.GetTable(Other);
        V := RecRef;
        asserterror Page.RunModal(Page::"NB NS List False", V);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97976 "NB NS C RecRef False Run"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.GetTable(Other);
        V := RecRef;
        asserterror Page.Run(Page::"NB NS List False", V);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97977 "NB NS C RecRef Temp Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.Open(Database::"NB NS Other", true);
        V := RecRef;
        asserterror Act := Page.RunModal(Page::"NB NS List False", V);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97978 "NB NS C RecRef Unset Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        RecRef.GetTable(Other);
        V := RecRef;
        asserterror Act := Page.RunModal(Page::"NB NS List Unset", V);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97979 "NB NS C Zero False Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(0, LookF);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97980 "NB NS C Zero False Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.RunModal(0, LookF);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97981 "NB NS C Zero False Run"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.Run(0, LookF);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97982 "NB NS C Zero Unset Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(0, LookU);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97983 "NB NS C Zero Unset Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Page.RunModal(0, LookU);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97984 "NB NS C Zero Temp Used"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(0, LookT);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97985 "NB NS C Temp PageTyped"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: Page "NB NS List False"; var Response: Action)
    begin
        Opened += 1;
        Response := Action::LookupOK;
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(Page::"NB NS List False", Temp);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97986 "NB NS C Temp NoHandler"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(Page::"NB NS List False", Temp);
        if (GetLastErrorCode() <> 'TableIdMismatch') or (Opened <> 0) then
            Error('code %1, text %2, opened %3', GetLastErrorCode(), GetLastErrorText(), Opened);
    end;
}

codeunit 97987 "NB NS U Zero Card Used"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS Card")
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
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Act := Page.RunModal(0, LookC);
    end;
}

codeunit 97988 "NB NS U Zero Card PageTyped"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: Page "NB NS Card"; var Response: Action)
    begin
        Opened += 1;
        Response := Action::LookupOK;
    end;

    [Test]
    [HandlerFunctions('Handle')]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Act := Page.RunModal(0, LookC);
        if (Opened <> 1) or (Act <> Act::LookupOK) then
            Error('opened %1, action %2', Opened, Act);
    end;
}

codeunit 97989 "NB NS U Zero Card NoHandler"
{
    Subtype = Test;

    var
        Opened: Integer;


    [Test]
    procedure Cell()
    var
        Other: Record "NB NS Other";
        Temp: Record "NB NS Other" temporary;
        LookF: Record "NB NS Lookup False";
        LookU: Record "NB NS Lookup Unset";
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        asserterror Act := Page.RunModal(0, LookC);
        if GetLastErrorCode() = 'TableIdMismatch' then
            Error('mismatch');
    end;
}

codeunit 97990 "NB NS U Zero Card Stmt"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS Card")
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
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Page.RunModal(0, LookC);
        if Opened <> 1 then
            Error('opened %1', Opened);
    end;
}

codeunit 97991 "NB NS U Document Used"
{
    Subtype = Test;

    var
        Opened: Integer;

    [ModalPageHandler]
    procedure Handle(var P: TestPage "NB NS Document")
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
        LookT: Record "NB NS Lookup False" temporary;
        LookC: Record "NB NS Lookup Card";
        RecRef: RecordRef;
        V: Variant;
        Act: Action;
    begin
        Opened := 0;
        Act := Page.RunModal(Page::"NB NS Document", Other);
        if Opened <> 1 then
            Error('opened %1', Opened);
    end;
}
