codeunit 50157 "BVX Prepared Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVX Log";

    [Test]
    procedure Prepared_PageEvent_Group0()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_Group2()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_Group4()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_Key()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_Descending()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_KeyDescending()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_Marks()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_PageEvent_LoadNoRead()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_LoadGet()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_AutoCalc()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageEvent_Company()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Pag.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_PageEvent_LoadThenReset()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(21, false);
        Row.SetLoadFields(Txt);
        Pag.RaiseOne(Row);
        Check('A( ld=TQN)');
    end;

    [Test]
    procedure Prepared_ReportEvent_Group0()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_Group2()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_Group4()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_Key()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_Descending()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_KeyDescending()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_Marks()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_ReportEvent_LoadNoRead()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_LoadGet()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_AutoCalc()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportEvent_Company()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Rep.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_ReportEvent_LoadThenReset()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(21, false);
        Row.SetLoadFields(Txt);
        Rep.RaiseOne(Row);
        Check('A( ld=TQN)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_Group0()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_Group2()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_Group4()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_Key()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_Descending()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_KeyDescending()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_Marks()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_LoadNoRead()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_LoadGet()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_AutoCalc()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_Company()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Other.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_TableExtensionEvent_LoadThenReset()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(21, false);
        Row.SetLoadFields(Txt);
        Other.RaiseOneX(Row);
        Check('A( ld=TQN)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_Group0()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_Group2()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_Group4()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_Key()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_Descending()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_KeyDescending()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_Marks()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_LoadNoRead()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_LoadGet()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_AutoCalc()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_Company()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Pag.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_PageExtensionEvent_LoadThenReset()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(21, false);
        Row.SetLoadFields(Txt);
        Pag.RaiseOneX(Row);
        Check('A( ld=TQN)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_Group0()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_Group2()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_Group4()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_Key()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_Descending()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_KeyDescending()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_Marks()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_LoadNoRead()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_LoadGet()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_AutoCalc()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_Company()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Rep.RaiseOneX(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_ReportExtensionEvent_LoadThenReset()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(21, false);
        Row.SetLoadFields(Txt);
        Rep.RaiseOneX(Row);
        Check('A( ld=TQN)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_Group0()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_Group2()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_Group4()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_Key()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_Descending()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_KeyDescending()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_Marks()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_LoadNoRead()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_LoadGet()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_AutoCalc()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_Company()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Port.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_XmlPortEvent_LoadThenReset()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(21, false);
        Row.SetLoadFields(Txt);
        Port.RaiseOne(Row);
        Check('A( ld=TQN)');
    end;

    [Test]
    procedure Prepared_QueryEvent_Group0()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_Group2()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_Group4()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_Key()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_Descending()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_KeyDescending()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_Marks()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_QueryEvent_LoadNoRead()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_LoadGet()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_AutoCalc()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_QueryEvent_Company()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Que.RaiseOne(Row);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_QueryEvent_LoadThenReset()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(21, false);
        Row.SetLoadFields(Txt);
        Que.RaiseOne(Row);
        Check('A( ld=TQN)');
    end;

    [Test]
    procedure Prepared_PageExtension_Group0_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Group2_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Group4_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Key_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Descending_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_KeyDescending_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Marks_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_PageExtension_LoadNoRead_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_LoadGet_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_AutoCalc_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Company_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_PageExtension_Group0_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetRange(Qty, 20, 30);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Group2_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.FilterGroup(2);
        TRow.SetRange(Qty, 20, 30);
        TRow.FilterGroup(0);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Group4_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.FilterGroup(4);
        TRow.SetRange(Qty, 20, 30);
        TRow.FilterGroup(0);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Key_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetCurrentKey(Qty);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Descending_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.Ascending(false);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_KeyDescending_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetCurrentKey(Qty);
        TRow.Ascending(false);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Marks_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.Mark(true);
        TRow.MarkedOnly(true);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_PageExtension_LoadNoRead_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetLoadFields(Txt);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_LoadGet_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetLoadFields(Txt);
        TRow.Get(1);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_AutoCalc_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetAutoCalcFields(Total);
        TRow.Get(1);
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_PageExtension_Company_Temporary()
    var
        Pag: Page "BVX Page";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.ChangeCompany(Log.OtherCompany());
        Pag.TakeStoredX(TRow);
        Log.Caller(TRow);
        Check('pagx( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false other)');
    end;

    [Test]
    procedure Prepared_XmlPort_Group0_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Group2_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Group4_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Key_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Descending_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_KeyDescending_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Marks_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_XmlPort_LoadNoRead_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_LoadGet_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_AutoCalc_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Company_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_XmlPort_Group0_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetRange(Qty, 20, 30);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Group2_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.FilterGroup(2);
        TRow.SetRange(Qty, 20, 30);
        TRow.FilterGroup(0);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Group4_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.FilterGroup(4);
        TRow.SetRange(Qty, 20, 30);
        TRow.FilterGroup(0);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Key_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetCurrentKey(Qty);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Descending_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.Ascending(false);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_KeyDescending_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetCurrentKey(Qty);
        TRow.Ascending(false);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Marks_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.Mark(true);
        TRow.MarkedOnly(true);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_XmlPort_LoadNoRead_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetLoadFields(Txt);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_LoadGet_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetLoadFields(Txt);
        TRow.Get(1);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_AutoCalc_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetAutoCalcFields(Total);
        TRow.Get(1);
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_XmlPort_Company_Temporary()
    var
        Port: XmlPort "BVX Port";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.ChangeCompany(Log.OtherCompany());
        Port.TakeStored(TRow);
        Log.Caller(TRow);
        Check('xml( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false other)');
    end;

    [Test]
    procedure Prepared_Query_Group0_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetRange(Qty, 20, 30);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Group2_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(2);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Group4_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.FilterGroup(4);
        Row.SetRange(Qty, 20, 30);
        Row.FilterGroup(0);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Key_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Descending_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Ascending(false);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_KeyDescending_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.SetCurrentKey(Qty);
        Row.Ascending(false);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Marks_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_Query_LoadNoRead_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_LoadGet_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_AutoCalc_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Company_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(20, false);
        Row.Get(1);
        Row.ChangeCompany(Log.OtherCompany());
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false other)');
    end;

    [Test]
    procedure Prepared_Query_Group0_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetRange(Qty, 20, 30);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Group2_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.FilterGroup(2);
        TRow.SetRange(Qty, 20, 30);
        TRow.FilterGroup(0);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Group4_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.FilterGroup(4);
        TRow.SetRange(Qty, 20, 30);
        TRow.FilterGroup(0);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=2 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Key_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetCurrentKey(Qty);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Qty asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Descending_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.Ascending(false);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_KeyDescending_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetCurrentKey(Qty);
        TRow.Ascending(false);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Qty asc=false n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Marks_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.Mark(true);
        TRow.MarkedOnly(true);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true)');
    end;

    [Test]
    procedure Prepared_Query_LoadNoRead_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetLoadFields(Txt);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_LoadGet_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetLoadFields(Txt);
        TRow.Get(1);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_AutoCalc_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.SetAutoCalcFields(Total);
        TRow.Get(1);
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=100 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=100 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Prepared_Query_Company_Temporary()
    var
        Que: Query "BVX Query";
        TRow: Record "BVX Row" temporary;
    begin
        Start(20, false);
        FillTemp(TRow);
        TRow.ChangeCompany(Log.OtherCompany());
        Que.TakeStored(TRow);
        Log.Caller(TRow);
        Check('que( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false fg=0 g0= g2= g4= get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false other)');
    end;

    local procedure Check(Expected: Text)
    begin
        if Expected.Trim() <> Log.All().Trim() then
            Error('expected %1, got %2', Expected, Log.All());
    end;

    /// Three rows with one line each, no row in the cache.
    local procedure Start(Act: Integer; OwnLoad: Boolean)
    var
        Row: Record "BVX Row";
        Line: Record "BVX Line";
        I: Integer;
    begin
        Row.DeleteAll();
        Line.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Txt := 'row' + Format(I);
            Row.Qty := 10 * I;
            Row.Note := 'note' + Format(I);
            Row.Insert();
            Line.Id := I;
            Line.RowId := I;
            Line.Amt := 100 * I;
            Line.Insert();
        end;
        SelectLatestVersion();
        Log.Start(Act, OwnLoad);
    end;

    local procedure FillTemp(var TRow: Record "BVX Row" temporary)
    var
        I: Integer;
    begin
        for I := 1 to 3 do begin
            TRow.Id := I;
            TRow.Txt := 'temp' + Format(I);
            TRow.Qty := 10 * I;
            TRow.Insert();
        end;
        TRow.Get(1);
    end;
}
