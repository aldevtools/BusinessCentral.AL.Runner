// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveas-method
// Scope: in-scope
// Fixtures used: reports 96947, 96948, 96963 - 96979 and 96987, table 96988 and codeunit 96989 of RxRvwTriggerFixtures.al; tables, enums and
//   codeunit RX Rvw Lib (96895) of RxRvwFixtures.al
// Probe (al-runner issue 10585): more shapes of RXRvwBodyTests.Codeunit.al. Trees with OnPreDataItem, OnPostDataItem or a writing
//   OnAfterGetRecord on one of the three items; the test also asserts what the triggers wrote. And a report with a DefaultRenderingLayout
//   under a temporary user-defined layout selection, over a stored Report Layout Selection row of the company that selects Word or RDLC.
// BC versions: 27 - 29

codeunit 96949 "RX Rvw Trigger Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "RX Rvw Lib";

    [Test]
    procedure HeadPreEmpty_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Head PreEmpty", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadPreEmpty_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Head PreEmpty", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadPreVar_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Head PreVar", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadPreVar_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Head PreVar", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadPostEmpty_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Head PostEmpty", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadPostEmpty_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Head PostEmpty", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadPostVar_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Head PostVar", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadPostVar_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Head PostVar", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadModify_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Head Modify", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWMOD;RXRVWMOD;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadModify_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Head Modify", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWMOD;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure HeadInsert_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Head Insert", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted 1 2');
    end;

    [Test]
    procedure HeadInsert_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Head Insert", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted 1');
    end;

    [Test]
    procedure LinePreEmpty_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Line PreEmpty", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LinePreEmpty_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Line PreEmpty", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LinePreVar_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Line PreVar", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LinePreVar_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Line PreVar", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LinePostEmpty_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Line PostEmpty", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LinePostEmpty_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Line PostEmpty", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LinePostVar_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Line PostVar", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LinePostVar_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Line PostVar", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LineModify_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Line Modify", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWMOD;RXRVWMOD;inserted');
    end;

    [Test]
    procedure LineModify_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Line Modify", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWMOD;RXRVWKID2;inserted');
    end;

    [Test]
    procedure LineInsert_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Line Insert", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted 1 2');
    end;

    [Test]
    procedure LineInsert_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Line Insert", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted 1');
    end;

    [Test]
    procedure NotePreEmpty_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Note PreEmpty", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NotePreEmpty_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Note PreEmpty", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NotePreVar_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Note PreVar", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NotePreVar_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Note PreVar", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NotePostEmpty_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Note PostEmpty", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NotePostEmpty_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Note PostEmpty", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NotePostVar_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Note PostVar", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NotePostVar_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Note PostVar", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NoteModify_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Note Modify", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWMOD;RXRVWMOD;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NoteModify_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Note Modify", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWMOD;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted');
    end;

    [Test]
    procedure NoteInsert_UsedPlain()
    begin
        RunTrg(Report::"RX Rvw T Note Insert", "RX Rvw Form"::UsedPlain, "RX Rvw Temp"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted 1 1');
    end;

    [Test]
    procedure NoteInsert_SelectionsForm()
    begin
        RunTrg(Report::"RX Rvw T Note Insert", "RX Rvw Form"::StatementRecord, "RX Rvw Temp"::EmptySelection, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)', 'RXRVWROW1;RXRVWROW2;RXRVWKID1;RXRVWKID2;inserted 1');
    end;

    [Test]
    procedure Temp_WordOnly_NoRow_UsedPlain()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::UsedPlain, "RX Rvw Stored"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_NoRow_Statement()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::Statement, "RX Rvw Stored"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_NoRow_StatementRecord()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::StatementRecord, "RX Rvw Stored"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_NoRow_UsedRecord()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::UsedRecord, "RX Rvw Stored"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_WordRow_UsedPlain()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::UsedPlain, "RX Rvw Stored"::WordCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_WordRow_Statement()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::Statement, "RX Rvw Stored"::WordCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_WordRow_StatementRecord()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::StatementRecord, "RX Rvw Stored"::WordCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_WordRow_UsedRecord()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::UsedRecord, "RX Rvw Stored"::WordCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_RdlcRow_UsedPlain()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::UsedPlain, "RX Rvw Stored"::RdlcCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_RdlcRow_Statement()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::Statement, "RX Rvw Stored"::RdlcCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_RdlcRow_StatementRecord()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::StatementRecord, "RX Rvw Stored"::RdlcCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordOnly_RdlcRow_UsedRecord()
    begin
        Stored(Report::"RX Rvw E Word", "RX Rvw Form"::UsedRecord, "RX Rvw Stored"::RdlcCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_NoRow_UsedPlain()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::UsedPlain, "RX Rvw Stored"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_NoRow_Statement()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::Statement, "RX Rvw Stored"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_NoRow_StatementRecord()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::StatementRecord, "RX Rvw Stored"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_NoRow_UsedRecord()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::UsedRecord, "RX Rvw Stored"::None, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_WordRow_UsedPlain()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::UsedPlain, "RX Rvw Stored"::WordCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_WordRow_Statement()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::Statement, "RX Rvw Stored"::WordCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_WordRow_StatementRecord()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::StatementRecord, "RX Rvw Stored"::WordCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_WordRow_UsedRecord()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::UsedRecord, "RX Rvw Stored"::WordCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_RdlcRow_UsedPlain()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::UsedPlain, "RX Rvw Stored"::RdlcCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_RdlcRow_Statement()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::Statement, "RX Rvw Stored"::RdlcCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_RdlcRow_StatementRecord()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::StatementRecord, "RX Rvw Stored"::RdlcCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    [Test]
    procedure Temp_WordAndRdlc_RdlcRow_UsedRecord()
    begin
        Stored(Report::"RX Rvw E Rdlc", "RX Rvw Form"::UsedRecord, "RX Rvw Stored"::RdlcCompany, 'rgb(1, 2, 3)|rgba(4,5,6,0.5)|rgb(7, 8, 9)|rgb(1, 2, 3)');
    end;

    // Two rows in each table, the save in the form with the head table filtered to row 1 where the form takes a record reference, then the
    // body and the rows as the triggers left them.
    local procedure RunTrg(ReportId: Integer; Form: Enum "RX Rvw Form"; Temp: Enum "RX Rvw Temp"; Colors: Text; Written: Text)
    var
        TrgRow: Record "RX Rvw Trg Row";
        TempBlob: Codeunit "Temp Blob";
        Got: Text;
    begin
        Lib.Rows(2);
        TrgRow.DeleteAll();
        Lib.Cleanup(ReportId);
        Lib.SetTemp(ReportId, Temp.AsInteger());
        Lib.Save(ReportId, Form.AsInteger(), "RX Rvw Rec"::HeadFiltered.AsInteger(), TempBlob);
        Got := Lib.Body(TempBlob);
        Lib.Cleanup(ReportId);
        if State() <> Written then
            Error('RX Rvw: written %1, want %2', State(), Written);
    end;

    // The stored row of the company, then the temporary user-defined layout (four static colors; the report's own Word layout holds two).
    local procedure Stored(ReportId: Integer; Form: Enum "RX Rvw Form"; Stored: Enum "RX Rvw Stored"; Colors: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        Got: Text;
    begin
        Lib.Rows(2);
        Lib.Cleanup(ReportId);
        Lib.Store(ReportId, Stored.AsInteger());
        Lib.SetTemp(ReportId, "RX Rvw Temp"::TenantLayout.AsInteger());
        Lib.Save(ReportId, Form.AsInteger(), "RX Rvw Rec"::HeadFiltered.AsInteger(), TempBlob);
        Got := Lib.Body(TempBlob);
        Lib.Cleanup(ReportId);
    end;

    // The Txt of the head rows and of the child rows, then the numbers a trigger inserted.
    local procedure State(): Text
    var
        Row: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        TrgRow: Record "RX Rvw Trg Row";
        Result: Text;
    begin
        if Row.FindSet() then
            repeat
                Result += Row.Txt + ';';
            until Row.Next() = 0;
        if Kid.FindSet() then
            repeat
                Result += Kid.Txt + ';';
            until Kid.Next() = 0;
        Result += 'inserted';
        if TrgRow.FindSet() then
            repeat
                Result += ' ' + Format(TrgRow.Num);
            until TrgRow.Next() = 0;
        exit(Result);
    end;
}
