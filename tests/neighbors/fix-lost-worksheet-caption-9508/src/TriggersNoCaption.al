// Neighbor rows for al-runner issue 9508 next to DataCaptionKeptOpenTriggers.al (corpus PR 1471): the same opens of its Pure pages
// as there, without the Caption read (which still refuses), with the values that file asserts. Not a pin.
codeunit 82830 "DKN Triggers Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "DKT Log";
        Reads: Text;

    [Test]
    procedure NInit_Pure_Trap_Empty_NoCaption()
    var
        NavPage: Page "DKT N Init Pure";
        P: TestPage "DKT N Init Pure";
        HasFirst: Boolean;
        Got: Text;
    begin
        Log.Wipe(0);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        Log.Add('after run');
        HasFirst := P.First();
        Got := StrSubstNo('doc=%1 filter=%2 first=%3 name=%4 next=%5', P.DocCtl.Value, P.Filter.GetFilter("Entry No."), HasFirst, P.NameCtl.Value, P.Next());
        Check('reads', 'doc=D1 filter= first=No name= next=No', Got);
        Check('enabled', 'Yes', Format(P.Show.Enabled()));
        Check('log', 'OnInit doc= | OnOpenPage | after run', Log.Joined());
        P.Close();
        Check('log after close', 'OnInit doc= | OnOpenPage | after run', Log.Joined());
    end;

    [Test]
    procedure NInit_Pure_Trap_OneRow_NoCaption()
    var
        NavPage: Page "DKT N Init Pure";
        P: TestPage "DKT N Init Pure";
        HasFirst: Boolean;
        Got: Text;
    begin
        Log.Wipe(1);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        Log.Add('after run');
        HasFirst := P.First();
        Got := StrSubstNo('doc=%1 filter=%2 first=%3 name=%4 next=%5', P.DocCtl.Value, P.Filter.GetFilter("Entry No."), HasFirst, P.NameCtl.Value, P.Next());
        Check('reads', 'doc=D1 filter= first=Yes name=Doc D1 next=No', Got);
        Check('enabled', 'Yes', Format(P.Show.Enabled()));
        Check('log', 'OnInit doc= | OnOpenPage | after run', Log.Joined());
        P.Close();
        Check('log after close', 'OnInit doc= | OnOpenPage | after run', Log.Joined());
    end;

    [Test]
    procedure NClose_Pure_Trap_Empty_NoCaption()
    var
        NavPage: Page "DKT N Close Pure";
        P: TestPage "DKT N Close Pure";
        HasFirst: Boolean;
        Got: Text;
    begin
        Log.Wipe(0);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        Log.Add('after run');
        HasFirst := P.First();
        Got := StrSubstNo('doc=%1 filter=%2 first=%3 name=%4 next=%5', P.DocCtl.Value, P.Filter.GetFilter("Entry No."), HasFirst, P.NameCtl.Value, P.Next());
        Check('reads', 'doc=D1 filter= first=No name= next=No', Got);
        Check('log', 'OnOpenPage | after run', Log.Joined());
        P.Close();
        Check('log after close', 'OnOpenPage | after run | OnClosePage rows=0', Log.Joined());
    end;

    [Test]
    procedure NClose_Pure_Trap_OneRow_NoCaption()
    var
        NavPage: Page "DKT N Close Pure";
        P: TestPage "DKT N Close Pure";
        HasFirst: Boolean;
        Got: Text;
    begin
        Log.Wipe(1);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        Log.Add('after run');
        HasFirst := P.First();
        Got := StrSubstNo('doc=%1 filter=%2 first=%3 name=%4 next=%5', P.DocCtl.Value, P.Filter.GetFilter("Entry No."), HasFirst, P.NameCtl.Value, P.Next());
        Check('reads', 'doc=D1 filter= first=Yes name=Doc D1 next=No', Got);
        Check('log', 'OnOpenPage | after run', Log.Joined());
        P.Close();
        Check('log after close', 'OnOpenPage | after run | OnClosePage rows=1', Log.Joined());
    end;

    [Test]
    procedure NBoth_Pure_Trap_Empty_NoCaption()
    var
        NavPage: Page "DKT N Both Pure";
        P: TestPage "DKT N Both Pure";
        HasFirst: Boolean;
        Got: Text;
    begin
        Log.Wipe(0);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        Log.Add('after run');
        HasFirst := P.First();
        Got := StrSubstNo('doc=%1 filter=%2 first=%3 name=%4 next=%5', P.DocCtl.Value, P.Filter.GetFilter("Entry No."), HasFirst, P.NameCtl.Value, P.Next());
        Check('reads', 'doc=D1 filter= first=No name= next=No', Got);
        Check('enabled', 'Yes', Format(P.Show.Enabled()));
        Check('log', 'OnInit doc= | OnOpenPage | after run', Log.Joined());
        P.Close();
        Check('log after close', 'OnInit doc= | OnOpenPage | after run | OnClosePage rows=0', Log.Joined());
    end;

    [Test]
    procedure NBoth_Pure_Trap_OneRow_NoCaption()
    var
        NavPage: Page "DKT N Both Pure";
        P: TestPage "DKT N Both Pure";
        HasFirst: Boolean;
        Got: Text;
    begin
        Log.Wipe(1);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        Log.Add('after run');
        HasFirst := P.First();
        Got := StrSubstNo('doc=%1 filter=%2 first=%3 name=%4 next=%5', P.DocCtl.Value, P.Filter.GetFilter("Entry No."), HasFirst, P.NameCtl.Value, P.Next());
        Check('reads', 'doc=D1 filter= first=Yes name=Doc D1 next=No', Got);
        Check('enabled', 'Yes', Format(P.Show.Enabled()));
        Check('log', 'OnInit doc= | OnOpenPage | after run', Log.Joined());
        P.Close();
        Check('log after close', 'OnInit doc= | OnOpenPage | after run | OnClosePage rows=1', Log.Joined());
    end;

    [Test]
    procedure NNoOpen_Pure_Trap_Empty_NoCaption()
    var
        NavPage: Page "DKT N NoOpen Pure";
        P: TestPage "DKT N NoOpen Pure";
        HasFirst: Boolean;
        Got: Text;
    begin
        Log.Wipe(0);
        P.Trap();
        NavPage.SetDoc('D1');
        NavPage.Run();
        Log.Add('after run');
        HasFirst := P.First();
        Got := StrSubstNo('doc=%1 filter=%2 first=%3 name=%4 next=%5', P.DocCtl.Value, P.Filter.GetFilter("Entry No."), HasFirst, P.NameCtl.Value, P.Next());
        Check('reads', 'doc=D1 filter= first=No name= next=No', Got);
        Check('enabled', 'Yes', Format(P.Show.Enabled()));
        Check('log', 'OnInit doc= | after run', Log.Joined());
        P.Close();
        Check('log after close', 'OnInit doc= | after run | OnClosePage rows=0', Log.Joined());
    end;

    [Test]
    [HandlerFunctions('HInit')]
    procedure LInit_Pure_Modal_Empty_NoCaption()
    var
        LinesPage: Page "DKT L Init Pure";
        View: Record "DKT Entry" temporary;
    begin
        Log.Wipe(0);
        Reads := '';
        View.SetRange("Entry No.", 1);
        LinesPage.SetSource('Src');
        LinesPage.SetTableView(View);
        LinesPage.RunModal();
        Log.Add('after run');
        Check('reads', 'first=No qty= filter=1 qtyfilter= enabled=Yes', Reads);
        Check('log', 'OnInit | OnOpenPage | H0 | H1 | after run', Log.Joined());
    end;

    [Test]
    [HandlerFunctions('HInit')]
    procedure LInit_Pure_Modal_OneRow_NoCaption()
    var
        LinesPage: Page "DKT L Init Pure";
        View: Record "DKT Entry" temporary;
    begin
        Log.Wipe(1);
        Reads := '';
        View.SetRange("Entry No.", 1);
        LinesPage.SetSource('Src');
        LinesPage.SetTableView(View);
        LinesPage.RunModal();
        Log.Add('after run');
        Check('reads', 'first=Yes qty=7.00 filter=1 qtyfilter= enabled=Yes', Reads);
        Check('log', 'OnInit | OnOpenPage | H0 | H1 | after run', Log.Joined());
    end;

    [Test]
    [HandlerFunctions('HClose')]
    procedure LClose_Pure_Modal_Empty_NoCaption()
    var
        LinesPage: Page "DKT L Close Pure";
        View: Record "DKT Entry" temporary;
    begin
        Log.Wipe(0);
        Reads := '';
        View.SetRange("Entry No.", 1);
        LinesPage.SetSource('Src');
        LinesPage.SetTableView(View);
        LinesPage.RunModal();
        Log.Add('after run');
        Check('reads', 'first=No qty= filter=1 qtyfilter= enabled=Yes', Reads);
        Check('log', 'OnOpenPage | H0 | H1 | OnClosePage rows=0 | after run', Log.Joined());
    end;

    [Test]
    [HandlerFunctions('HClose')]
    procedure LClose_Pure_Modal_OneRow_NoCaption()
    var
        LinesPage: Page "DKT L Close Pure";
        View: Record "DKT Entry" temporary;
    begin
        Log.Wipe(1);
        Reads := '';
        View.SetRange("Entry No.", 1);
        LinesPage.SetSource('Src');
        LinesPage.SetTableView(View);
        LinesPage.RunModal();
        Log.Add('after run');
        Check('reads', 'first=Yes qty=7.00 filter=1 qtyfilter= enabled=Yes', Reads);
        Check('log', 'OnOpenPage | H0 | H1 | OnClosePage rows=1 | after run', Log.Joined());
    end;

    [Test]
    [HandlerFunctions('HBoth')]
    procedure LBoth_Pure_Modal_Empty_NoCaption()
    var
        LinesPage: Page "DKT L Both Pure";
        View: Record "DKT Entry" temporary;
    begin
        Log.Wipe(0);
        Reads := '';
        View.SetRange("Entry No.", 1);
        LinesPage.SetSource('Src');
        LinesPage.SetTableView(View);
        LinesPage.RunModal();
        Log.Add('after run');
        Check('reads', 'first=No qty= filter=1 qtyfilter= enabled=Yes', Reads);
        Check('log', 'OnInit | OnOpenPage | H0 | H1 | OnClosePage rows=0 | after run', Log.Joined());
    end;

    [Test]
    [HandlerFunctions('HBoth')]
    procedure LBoth_Pure_Modal_OneRow_NoCaption()
    var
        LinesPage: Page "DKT L Both Pure";
        View: Record "DKT Entry" temporary;
    begin
        Log.Wipe(1);
        Reads := '';
        View.SetRange("Entry No.", 1);
        LinesPage.SetSource('Src');
        LinesPage.SetTableView(View);
        LinesPage.RunModal();
        Log.Add('after run');
        Check('reads', 'first=Yes qty=7.00 filter=1 qtyfilter= enabled=Yes', Reads);
        Check('log', 'OnInit | OnOpenPage | H0 | H1 | OnClosePage rows=1 | after run', Log.Joined());
    end;

    [Test]
    [HandlerFunctions('HNoOpen')]
    procedure LNoOpen_Pure_Modal_Empty_NoCaption()
    var
        LinesPage: Page "DKT L NoOpen Pure";
        View: Record "DKT Entry" temporary;
    begin
        Log.Wipe(0);
        Reads := '';
        View.SetRange("Entry No.", 1);
        LinesPage.SetSource('Src');
        LinesPage.SetTableView(View);
        LinesPage.RunModal();
        Log.Add('after run');
        Check('reads', 'first=No qty= filter=1 qtyfilter= enabled=Yes', Reads);
        Check('log', 'OnInit | H0 | H1 | OnClosePage rows=0 | after run', Log.Joined());
    end;

    [ModalPageHandler]
    procedure HInit(var P: TestPage "DKT L Init Pure")
    var
        HasFirst: Boolean;
        Enabled: Boolean;
    begin
        Log.Add('H0');
        Enabled := P.Calc.Enabled();
        P.Calc.Invoke();
        HasFirst := P.First();
        Reads := StrSubstNo('first=%1 qty=%2 filter=%3 qtyfilter=%4 enabled=%5', HasFirst, P.QtyCtl.Value, P.Filter.GetFilter("Entry No."), P.Filter.GetFilter(Qty), Enabled);
        Log.Add('H1');
    end;

    [ModalPageHandler]
    procedure HClose(var P: TestPage "DKT L Close Pure")
    var
        HasFirst: Boolean;
        Enabled: Boolean;
    begin
        Log.Add('H0');
        Enabled := P.Calc.Enabled();
        P.Calc.Invoke();
        HasFirst := P.First();
        Reads := StrSubstNo('first=%1 qty=%2 filter=%3 qtyfilter=%4 enabled=%5', HasFirst, P.QtyCtl.Value, P.Filter.GetFilter("Entry No."), P.Filter.GetFilter(Qty), Enabled);
        Log.Add('H1');
    end;

    [ModalPageHandler]
    procedure HBoth(var P: TestPage "DKT L Both Pure")
    var
        HasFirst: Boolean;
        Enabled: Boolean;
    begin
        Log.Add('H0');
        Enabled := P.Calc.Enabled();
        P.Calc.Invoke();
        HasFirst := P.First();
        Reads := StrSubstNo('first=%1 qty=%2 filter=%3 qtyfilter=%4 enabled=%5', HasFirst, P.QtyCtl.Value, P.Filter.GetFilter("Entry No."), P.Filter.GetFilter(Qty), Enabled);
        Log.Add('H1');
    end;

    [ModalPageHandler]
    procedure HNoOpen(var P: TestPage "DKT L NoOpen Pure")
    var
        HasFirst: Boolean;
        Enabled: Boolean;
    begin
        Log.Add('H0');
        Enabled := P.Calc.Enabled();
        P.Calc.Invoke();
        HasFirst := P.First();
        Reads := StrSubstNo('first=%1 qty=%2 filter=%3 qtyfilter=%4 enabled=%5', HasFirst, P.QtyCtl.Value, P.Filter.GetFilter("Entry No."), P.Filter.GetFilter(Qty), Enabled);
        Log.Add('H1');
    end;

    local procedure Check(Name: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, got <%3>', Name, Expected, Actual);
    end;
}
