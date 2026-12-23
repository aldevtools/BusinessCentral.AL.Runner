// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveas-method
// Scope: in-scope
// Fixtures used: reports 97041 - 97074 of RxRvwTriggerActionFixtures.al; tables, enums and codeunit RX Rvw Lib (96895) of
//   RxRvwFixtures.al; table 96988 of RxRvwTriggerFixtures.al
// Probe (al-runner issue 10585): what Report.SaveAs with Html answers, writes and puts into the e-mail body when an item trigger deletes,
//   raises an error, calls CurrReport.Skip, Break or Quit, commits, or writes rows a later item reads. Each case runs with the answer used and
//   as a statement with a RecordRef (head filtered to row 1) after an empty temporary layout selection.
// BC versions: 27 - 29

codeunit 97192 "RX Rvw Trigger Action Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "RX Rvw Lib";

    [Test]
    procedure DelHead_Used()
    begin
        Check(Run(Report::"RX Rvw U DelHead", false, false),
          'ans=true err= blob=true head  kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 101 11 21 2 102 12 21 body');
    end;

    [Test]
    procedure DelHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U DelHead", true, false),
          'err= blob=true head 2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 101 11 21 body');
    end;

    [Test]
    procedure ErrHead_Used()
    begin
        Check(Run(Report::"RX Rvw U ErrHead", false, true),
          'ans=false err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1');
    end;

    [Test]
    procedure ErrHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U ErrHead", true, true),
          'err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks');
    end;

    [Test]
    procedure SkipHead_Used()
    begin
        Check(Run(Report::"RX Rvw U SkipHead", false, false),
          'ans=false err=The report couldn’t be generated, because it was empty. Adjust your filters and try again. blob=false head 1:RXRVWMOD;2:RXRVWMOD; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 2');
    end;

    [Test]
    procedure SkipHead_Stmt()
    begin
        asserterror Run(Report::"RX Rvw U SkipHead", true, false);
        Lib.Cleanup(Report::"RX Rvw U SkipHead");
        Check(GetLastErrorText(),
          'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
    end;

    [Test]
    procedure BreakHead_Used()
    begin
        Check(Run(Report::"RX Rvw U BreakHead", false, false),
          'ans=false err=The report couldn’t be generated, because it was empty. Adjust your filters and try again. blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1');
    end;

    [Test]
    procedure BreakHead_Stmt()
    begin
        asserterror Run(Report::"RX Rvw U BreakHead", true, false);
        Lib.Cleanup(Report::"RX Rvw U BreakHead");
        Check(GetLastErrorText(),
          'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
    end;

    [Test]
    procedure QuitHead_Used()
    begin
        Check(Run(Report::"RX Rvw U QuitHead", false, false),
          'ans=false err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1');
    end;

    [Test]
    procedure QuitHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U QuitHead", true, false),
          'err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1');
    end;

    [Test]
    procedure DelLine_Used()
    begin
        Check(Run(Report::"RX Rvw U DelLine", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid  marks 1 11 111 21 2 12 112 21 body');
    end;

    [Test]
    procedure DelLine_Stmt()
    begin
        Check(Run(Report::"RX Rvw U DelLine", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 2:RXRVWKID2; marks 1 11 111 21 body');
    end;

    [Test]
    procedure ErrLine_Used()
    begin
        Check(Run(Report::"RX Rvw U ErrLine", false, true),
          'ans=false err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11');
    end;

    [Test]
    procedure ErrLine_Stmt()
    begin
        Check(Run(Report::"RX Rvw U ErrLine", true, true),
          'err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks');
    end;

    [Test]
    procedure SkipLine_Used()
    begin
        Check(Run(Report::"RX Rvw U SkipLine", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 2 12 21 body');
    end;

    [Test]
    procedure SkipLine_Stmt()
    begin
        Check(Run(Report::"RX Rvw U SkipLine", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 body');
    end;

    [Test]
    procedure BreakLine_Used()
    begin
        Check(Run(Report::"RX Rvw U BreakLine", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 2 12 21 body');
    end;

    [Test]
    procedure BreakLine_Stmt()
    begin
        Check(Run(Report::"RX Rvw U BreakLine", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 body');
    end;

    [Test]
    procedure QuitLine_Used()
    begin
        Check(Run(Report::"RX Rvw U QuitLine", false, false),
          'ans=false err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11');
    end;

    [Test]
    procedure QuitLine_Stmt()
    begin
        Check(Run(Report::"RX Rvw U QuitLine", true, false),
          'err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11');
    end;

    [Test]
    procedure DelNote_Used()
    begin
        Check(Run(Report::"RX Rvw U DelNote", false, false),
          'ans=true err= blob=true head  kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 121 2 12 21 121 body');
    end;

    [Test]
    procedure DelNote_Stmt()
    begin
        Check(Run(Report::"RX Rvw U DelNote", true, false),
          'err= blob=true head 2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 121 body');
    end;

    [Test]
    procedure ErrNote_Used()
    begin
        Check(Run(Report::"RX Rvw U ErrNote", false, true),
          'ans=false err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21');
    end;

    [Test]
    procedure ErrNote_Stmt()
    begin
        Check(Run(Report::"RX Rvw U ErrNote", true, true),
          'err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks');
    end;

    [Test]
    procedure SkipNote_Used()
    begin
        Check(Run(Report::"RX Rvw U SkipNote", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 2 12 21 body');
    end;

    [Test]
    procedure SkipNote_Stmt()
    begin
        Check(Run(Report::"RX Rvw U SkipNote", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 body');
    end;

    [Test]
    procedure BreakNote_Used()
    begin
        Check(Run(Report::"RX Rvw U BreakNote", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 2 12 21 body');
    end;

    [Test]
    procedure BreakNote_Stmt()
    begin
        Check(Run(Report::"RX Rvw U BreakNote", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 body');
    end;

    [Test]
    procedure QuitNote_Used()
    begin
        Check(Run(Report::"RX Rvw U QuitNote", false, false),
          'ans=false err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21');
    end;

    [Test]
    procedure QuitNote_Stmt()
    begin
        Check(Run(Report::"RX Rvw U QuitNote", true, false),
          'err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21');
    end;

    [Test]
    procedure ErrPreHead_Used()
    begin
        Check(Run(Report::"RX Rvw U ErrPreHead", false, true),
          'ans=false err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks');
    end;

    [Test]
    procedure ErrPreHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U ErrPreHead", true, true),
          'err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks');
    end;

    [Test]
    procedure ErrPostHead_Used()
    begin
        Check(Run(Report::"RX Rvw U ErrPostHead", false, true),
          'ans=false err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 2 12 21');
    end;

    [Test]
    procedure ErrPostHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U ErrPostHead", true, true),
          'err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks');
    end;

    [Test]
    procedure BreakPreHead_Used()
    begin
        Check(Run(Report::"RX Rvw U BreakPreHead", false, false),
          'ans=false err=The report couldn’t be generated, because it was empty. Adjust your filters and try again. blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 80');
    end;

    [Test]
    procedure BreakPreHead_Stmt()
    begin
        asserterror Run(Report::"RX Rvw U BreakPreHead", true, false);
        Lib.Cleanup(Report::"RX Rvw U BreakPreHead");
        Check(GetLastErrorText(),
          'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
    end;

    [Test]
    procedure BreakPreLine_Used()
    begin
        Check(Run(Report::"RX Rvw U BreakPreLine", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 81 21 2 81 21 body');
    end;

    [Test]
    procedure BreakPreLine_Stmt()
    begin
        Check(Run(Report::"RX Rvw U BreakPreLine", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 81 21 body');
    end;

    [Test]
    procedure QuitPreHead_Used()
    begin
        Check(Run(Report::"RX Rvw U QuitPreHead", false, false),
          'ans=false err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 80');
    end;

    [Test]
    procedure QuitPreHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U QuitPreHead", true, false),
          'err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 80');
    end;

    [Test]
    procedure QuitPostHead_Used()
    begin
        Check(Run(Report::"RX Rvw U QuitPostHead", false, false),
          'ans=false err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 2 12 21 90');
    end;

    [Test]
    procedure QuitPostHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U QuitPostHead", true, false),
          'err= blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 90');
    end;

    [Test]
    procedure CommitHead_Used()
    begin
        Check(Run(Report::"RX Rvw U CommitHead", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 101 11 21 2 102 12 21 body');
    end;

    [Test]
    procedure CommitHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U CommitHead", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 101 11 21 body');
    end;

    [Test]
    procedure CommitLine_Used()
    begin
        Check(Run(Report::"RX Rvw U CommitLine", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 111 21 2 12 112 21 body');
    end;

    [Test]
    procedure CommitLine_Stmt()
    begin
        Check(Run(Report::"RX Rvw U CommitLine", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 111 21 body');
    end;

    [Test]
    procedure CommitErrHead_Used()
    begin
        Check(Run(Report::"RX Rvw U CommitErrHead", false, true),
          'ans=false err=RXRVWBOOM blob=false head 1:RXRVWMOD;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1');
    end;

    [Test]
    procedure CommitErrHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U CommitErrHead", true, true),
          'err=RXRVWBOOM blob=false head 1:RXRVWMOD;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1');
    end;

    [Test]
    procedure ModErrHead_Used()
    begin
        Check(Run(Report::"RX Rvw U ModErrHead", false, true),
          'ans=false err=RXRVWBOOM blob=false head 1:RXRVWMOD;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1');
    end;

    [Test]
    procedure ModErrHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U ModErrHead", true, true),
          'err=RXRVWBOOM blob=false head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks');
    end;

    [Test]
    procedure HeadDelsKids_Used()
    begin
        Check(Run(Report::"RX Rvw U HeadDelsKids", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid  marks 1 101 21 2 102 21 body');
    end;

    [Test]
    procedure HeadDelsKids_Stmt()
    begin
        Check(Run(Report::"RX Rvw U HeadDelsKids", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 2:RXRVWKID2; marks 1 101 21 body');
    end;

    [Test]
    procedure HeadInsKid_Used()
    begin
        Check(Run(Report::"RX Rvw U HeadInsKid", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2;51:RXRVWNEW;52:RXRVWNEW; marks 1 101 11 61 21 2 102 12 62 21 body');
    end;

    [Test]
    procedure HeadInsKid_Stmt()
    begin
        Check(Run(Report::"RX Rvw U HeadInsKid", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2;51:RXRVWNEW; marks 1 101 11 61 21 body');
    end;

    [Test]
    procedure HeadModKids_Used()
    begin
        Check(Run(Report::"RX Rvw U HeadModKids", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWCHG;2:RXRVWCHG; marks 1 101 11 511 21 2 102 12 512 21 body');
    end;

    [Test]
    procedure HeadModKids_Stmt()
    begin
        Check(Run(Report::"RX Rvw U HeadModKids", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWCHG;2:RXRVWKID2; marks 1 101 11 511 21 body');
    end;

    [Test]
    procedure HeadDelsNext_Used()
    begin
        Check(Run(Report::"RX Rvw U HeadDelsNext", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 101 11 21 body');
    end;

    [Test]
    procedure HeadDelsNext_Stmt()
    begin
        Check(Run(Report::"RX Rvw U HeadDelsNext", true, false),
          'err= blob=true head 1:RXRVWROW1; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 101 11 21 body');
    end;

    [Test]
    procedure HeadInsNext_Used()
    begin
        Check(Run(Report::"RX Rvw U HeadInsNext", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2;3:; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 101 11 21 2 102 12 21 3 103 21 body');
    end;

    [Test]
    procedure HeadInsNext_Stmt()
    begin
        Check(Run(Report::"RX Rvw U HeadInsNext", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2;3:; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 101 11 21 body');
    end;

    [Test]
    procedure HeadPreInsHead_Used()
    begin
        Check(Run(Report::"RX Rvw U HeadPreInsHead", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2;3:; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 2 12 21 3 21 body');
    end;

    [Test]
    procedure HeadPreInsHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U HeadPreInsHead", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2;3:; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 21 body');
    end;

    [Test]
    procedure LineModHead_Used()
    begin
        Check(Run(Report::"RX Rvw U LineModHead", false, false),
          'ans=true err= blob=true head 1:RXRVWMOD;2:RXRVWMOD; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 111 21 2 12 112 21 body');
    end;

    [Test]
    procedure LineModHead_Stmt()
    begin
        Check(Run(Report::"RX Rvw U LineModHead", true, false),
          'err= blob=true head 1:RXRVWMOD;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 1 11 111 21 body');
    end;

    [Test]
    procedure HeadPostInsKid_Used()
    begin
        Check(Run(Report::"RX Rvw U HeadPostInsKid", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2;60:; marks 1 11 21 2 12 21 body');
    end;

    [Test]
    procedure HeadPostInsKid_Stmt()
    begin
        Check(Run(Report::"RX Rvw U HeadPostInsKid", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2;60:; marks 1 11 21 body');
    end;

    [Test]
    procedure AllTriggers_Used()
    begin
        Check(Run(Report::"RX Rvw U AllTriggers", false, false),
          'ans=true err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 80 30 81 31 91 82 32 92 30 81 31 91 82 32 92 90 body');
    end;

    [Test]
    procedure AllTriggers_Stmt()
    begin
        Check(Run(Report::"RX Rvw U AllTriggers", true, false),
          'err= blob=true head 1:RXRVWROW1;2:RXRVWROW2; kid 1:RXRVWKID1;2:RXRVWKID2; marks 80 30 81 31 91 82 32 92 90 body');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('RX Rvw: got %1, want %2', Got, Want);
    end;

    // Two rows in each table, committed; the save; then the answer, the error, the rows as the triggers left them, and the body.
    local procedure Run(ReportId: Integer; Statement: Boolean; Raises: Boolean): Text
    var
        TrgRow: Record "RX Rvw Trg Row";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Got: Text;
        Result: Text;
        Ok: Boolean;
    begin
        Lib.Rows(2);
        TrgRow.DeleteAll();
        Lib.Cleanup(ReportId);
        if Statement then
            Lib.SetTemp(ReportId, "RX Rvw Temp"::EmptySelection.AsInteger());
        Lib.Record_(RecRef, "RX Rvw Rec"::HeadFiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Commit();
        ClearLastError();
        if not Statement then begin
            Ok := Report.SaveAs(ReportId, '', ReportFormat::Html, OutS);
            Result := 'ans=' + Format(Ok, 0, 9) + ' ';
        end else
            if Raises then begin
                asserterror begin
                    Report.SaveAs(ReportId, '', ReportFormat::Html, OutS, RecRef);
                    Error('RXRVWNOERR');
                end;
            end else
                Report.SaveAs(ReportId, '', ReportFormat::Html, OutS, RecRef);
        Result += 'err=' + GetLastErrorText() + ' ';
        Result += 'blob=' + Format(TempBlob.HasValue(), 0, 9) + ' ';
        Result += State();
        Lib.Cleanup(ReportId);
        if TempBlob.HasValue() then begin
            Got := Lib.Body(TempBlob);
            Result += ' ' + 'body';
        end;
        exit(Result);
    end;

    // The ids and Txt of the head rows and of the child rows, then the marks of the triggers.
    local procedure State(): Text
    var
        Row: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        TrgRow: Record "RX Rvw Trg Row";
        Result: Text;
    begin
        Result := 'head ';
        if Row.FindSet() then
            repeat
                Result += Format(Row.Id) + ':' + Row.Txt + ';';
            until Row.Next() = 0;
        Result += ' kid ';
        if Kid.FindSet() then
            repeat
                Result += Format(Kid.Id) + ':' + Kid.Txt + ';';
            until Kid.Next() = 0;
        Result += ' marks';
        if TrgRow.FindSet() then
            repeat
                Result += ' ' + Format(TrgRow.Num);
            until TrgRow.Next() = 0;
        exit(Result);
    end;
}
