codeunit 50155 "BVX Call Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVX Log";

    [Test]
    procedure Codeunit_LoadNoRead()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Taker.TakeStored(Row);
        Log.Look('caller', Row);
        Check('cod( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure Codeunit_LoadGet()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Taker.TakeStored(Row);
        Log.Caller(Row);
        Check('cod( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Codeunit_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Taker.TakeStored(Row);
        Log.Look('caller', Row);
        Check('cod( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure Codeunit_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Taker.TakeStored(Row);
        Log.Look('caller', Row);
        Check('cod( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Codeunit_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Taker.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('cod( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Codeunit_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Taker.TakeStored(Row);
        Log.Look('caller', Row);
        Check('cod( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Codeunit_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Taker.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('cod( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Interface_LoadNoRead()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
        Take: Interface "BVX Take";
    begin
        Start(0, false);
        Take := Taker;
        Row.SetLoadFields(Txt);
        Take.TakeStored(Row);
        Log.Look('caller', Row);
        Check('cod( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure Interface_LoadGet()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
        Take: Interface "BVX Take";
    begin
        Start(0, false);
        Take := Taker;
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Take.TakeStored(Row);
        Log.Caller(Row);
        Check('cod( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Interface_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
        Take: Interface "BVX Take";
    begin
        Start(0, true);
        Take := Taker;
        Row.SetLoadFields(Txt);
        Take.TakeStored(Row);
        Log.Look('caller', Row);
        Check('cod( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure Interface_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
        Take: Interface "BVX Take";
    begin
        Start(0, false);
        Take := Taker;
        Row.SetAutoCalcFields(Total);
        Take.TakeStored(Row);
        Log.Look('caller', Row);
        Check('cod( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Interface_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
        Take: Interface "BVX Take";
    begin
        Start(0, false);
        Take := Taker;
        Row.SetAutoCalcFields(Total);
        Take.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('cod( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Interface_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
        Take: Interface "BVX Take";
    begin
        Start(0, false);
        Take := Taker;
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Take.TakeStored(Row);
        Log.Look('caller', Row);
        Check('cod( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Interface_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
        Take: Interface "BVX Take";
    begin
        Start(0, false);
        Take := Taker;
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Take.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('cod( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Table_LoadNoRead()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Other.TakeStored(Row);
        Log.Look('caller', Row);
        Check('tab( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure Table_LoadGet()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Other.TakeStored(Row);
        Log.Caller(Row);
        Check('tab( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Table_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Other.TakeStored(Row);
        Log.Look('caller', Row);
        Check('tab( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure Table_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Other.TakeStored(Row);
        Log.Look('caller', Row);
        Check('tab( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Table_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Other.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('tab( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Table_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Other.TakeStored(Row);
        Log.Look('caller', Row);
        Check('tab( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Table_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Other.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('tab( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Page_LoadNoRead()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Pag.TakeStored(Row);
        Log.Look('caller', Row);
        Check('pag( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure Page_LoadGet()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Pag.TakeStored(Row);
        Log.Caller(Row);
        Check('pag( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Page_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Pag.TakeStored(Row);
        Log.Look('caller', Row);
        Check('pag( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure Page_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Pag.TakeStored(Row);
        Log.Look('caller', Row);
        Check('pag( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Page_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Pag.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('pag( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Page_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Pag.TakeStored(Row);
        Log.Look('caller', Row);
        Check('pag( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Page_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Pag.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('pag( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Report_LoadNoRead()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Rep.TakeStored(Row);
        Log.Look('caller', Row);
        Check('rep( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure Report_LoadGet()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Rep.TakeStored(Row);
        Log.Caller(Row);
        Check('rep( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Report_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Rep.TakeStored(Row);
        Log.Look('caller', Row);
        Check('rep( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure Report_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Rep.TakeStored(Row);
        Log.Look('caller', Row);
        Check('rep( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Report_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Rep.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('rep( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Report_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Rep.TakeStored(Row);
        Log.Look('caller', Row);
        Check('rep( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Report_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Rep.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('rep( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure TableExtension_LoadNoRead()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Other.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('tabx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure TableExtension_LoadGet()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Other.TakeStoredX(Row);
        Log.Caller(Row);
        Check('tabx( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure TableExtension_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Other.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('tabx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure TableExtension_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Other.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('tabx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure TableExtension_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Other.TakeTempX(Row);
        Log.Look('caller', Row);
        Check('tabx( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure TableExtension_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Other.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('tabx( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure TableExtension_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Other.TakeTempX(Row);
        Log.Look('caller', Row);
        Check('tabx( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure PageExtension_LoadNoRead()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Pag.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('pagx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure PageExtension_LoadGet()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Pag.TakeStoredX(Row);
        Log.Caller(Row);
        Check('pagx( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure PageExtension_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Pag.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('pagx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure PageExtension_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Pag.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('pagx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure PageExtension_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Pag.TakeTempX(Row);
        Log.Look('caller', Row);
        Check('pagx( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure PageExtension_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Pag.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure PageExtension_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Pag.TakeTempX(Row);
        Log.Look('caller', Row);
        Check('pagx( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure ReportExtension_LoadNoRead()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Rep.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('repx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure ReportExtension_LoadGet()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Rep.TakeStoredX(Row);
        Log.Caller(Row);
        Check('repx( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure ReportExtension_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Rep.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('repx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure ReportExtension_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Rep.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('repx( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure ReportExtension_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Rep.TakeTempX(Row);
        Log.Look('caller', Row);
        Check('repx( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure ReportExtension_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Rep.TakeStoredX(Row);
        Log.Look('caller', Row);
        Check('repx( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure ReportExtension_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Rep.TakeTempX(Row);
        Log.Look('caller', Row);
        Check('repx( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure XmlPort_LoadNoRead()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Port.TakeStored(Row);
        Log.Look('caller', Row);
        Check('xml( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure XmlPort_LoadGet()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Port.TakeStored(Row);
        Log.Caller(Row);
        Check('xml( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure XmlPort_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Port.TakeStored(Row);
        Log.Look('caller', Row);
        Check('xml( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure XmlPort_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Port.TakeStored(Row);
        Log.Look('caller', Row);
        Check('xml( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure XmlPort_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Port.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('xml( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure XmlPort_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Port.TakeStored(Row);
        Log.Look('caller', Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure XmlPort_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Port.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('xml( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Query_LoadNoRead()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Que.TakeStored(Row);
        Log.Look('caller', Row);
        Check('que( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=T tot=0)');
    end;

    [Test]
    procedure Query_LoadGet()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(0, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Que.TakeStored(Row);
        Log.Caller(Row);
        Check('que( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Query_LoadNoReadOwn()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(0, true);
        Row.SetLoadFields(Txt);
        Que.TakeStored(Row);
        Log.Look('caller', Row);
        Check('que( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=Q tot=0 first:1 ld=Q tot=0)');
    end;

    [Test]
    procedure Query_AutoCalcNoRead_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Que.TakeStored(Row);
        Log.Look('caller', Row);
        Check('que( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Query_AutoCalcNoRead_Temp()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Que.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('que( ld= id=0 txt= tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld= id=0 txt= tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Query_AutoCalcGet_Stored()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Que.TakeStored(Row);
        Log.Look('caller', Row);
        Check('que( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Query_AutoCalcGet_Temp()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(0, false);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Que.TakeTemp(Row);
        Log.Look('caller', Row);
        Check('que( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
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
}

codeunit 50156 "BVX Event Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVX Log";

    [Test]
    procedure Event_Codeunit_Field()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(1, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Codeunit_Filter()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(2, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Codeunit_Position()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(3, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Codeunit_LoadFields()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(4, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Codeunit_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(12, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Codeunit_Company()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(5, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Codeunit_Key()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(8, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Codeunit_AutoCalc()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(9, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_Codeunit_Marks()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(10, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Codeunit_CalcFields()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(11, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Codeunit_FilterGroups()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(13, false);
        Row.Get(1);
        Taker.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_Codeunit_Field()
    var
        Row: Record "BVX Row";
        Taker: Codeunit "BVX Taker";
    begin
        Start(1, false);
        Row.Get(1);
        Taker.Raise(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Table_Field()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(1, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Table_Filter()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(2, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Table_Position()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(3, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Table_LoadFields()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(4, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Table_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(12, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Table_Company()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(5, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Table_Key()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(8, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Table_AutoCalc()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(9, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_Table_Marks()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(10, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Table_CalcFields()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(11, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Table_FilterGroups()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(13, false);
        Row.Get(1);
        Other.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_Table_Field()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(1, false);
        Row.Get(1);
        Other.Raise(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Page_Field()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(1, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Page_Filter()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(2, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Page_Position()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(3, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Page_LoadFields()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(4, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Page_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(12, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Page_Company()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(5, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Page_Key()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(8, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Page_AutoCalc()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(9, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_Page_Marks()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(10, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Page_CalcFields()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(11, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Page_FilterGroups()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(13, false);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_Page_Field()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(1, false);
        Row.Get(1);
        Pag.Raise(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Report_Field()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(1, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Report_Filter()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(2, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Report_Position()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(3, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Report_LoadFields()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(4, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Report_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(12, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Report_Company()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(5, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Report_Key()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(8, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Report_AutoCalc()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(9, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_Report_Marks()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(10, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Report_CalcFields()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(11, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Report_FilterGroups()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(13, false);
        Row.Get(1);
        Rep.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_Report_Field()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(1, false);
        Row.Get(1);
        Rep.Raise(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_TableExtension_Field()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(1, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_TableExtension_Filter()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(2, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_TableExtension_Position()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(3, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_TableExtension_LoadFields()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(4, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_TableExtension_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(12, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_TableExtension_Company()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(5, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_TableExtension_Key()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(8, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_TableExtension_AutoCalc()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(9, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_TableExtension_Marks()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(10, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_TableExtension_CalcFields()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(11, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_TableExtension_FilterGroups()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(13, false);
        Row.Get(1);
        Other.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_TableExtension_Field()
    var
        Row: Record "BVX Row";
        Other: Record "BVX Row";
    begin
        Start(1, false);
        Row.Get(1);
        Other.RaiseX(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_PageExtension_Field()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(1, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_PageExtension_Filter()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(2, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_PageExtension_Position()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(3, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_PageExtension_LoadFields()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(4, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_PageExtension_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(12, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_PageExtension_Company()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(5, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_PageExtension_Key()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(8, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_PageExtension_AutoCalc()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(9, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_PageExtension_Marks()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(10, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_PageExtension_CalcFields()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(11, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_PageExtension_FilterGroups()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(13, false);
        Row.Get(1);
        Pag.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_PageExtension_Field()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(1, false);
        Row.Get(1);
        Pag.RaiseX(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_ReportExtension_Field()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(1, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_ReportExtension_Filter()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(2, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_ReportExtension_Position()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(3, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_ReportExtension_LoadFields()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(4, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_ReportExtension_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(12, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_ReportExtension_Company()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(5, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_ReportExtension_Key()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(8, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_ReportExtension_AutoCalc()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(9, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_ReportExtension_Marks()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(10, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_ReportExtension_CalcFields()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(11, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_ReportExtension_FilterGroups()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(13, false);
        Row.Get(1);
        Rep.RaiseX(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_ReportExtension_Field()
    var
        Row: Record "BVX Row";
        Rep: Report "BVX Report";
    begin
        Start(1, false);
        Row.Get(1);
        Rep.RaiseX(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_XmlPort_Field()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(1, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_XmlPort_Filter()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(2, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_XmlPort_Position()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(3, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_XmlPort_LoadFields()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(4, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_XmlPort_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(12, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_XmlPort_Company()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(5, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_XmlPort_Key()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(8, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_XmlPort_AutoCalc()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(9, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_XmlPort_Marks()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(10, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_XmlPort_CalcFields()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(11, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_XmlPort_FilterGroups()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(13, false);
        Row.Get(1);
        Port.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_XmlPort_Field()
    var
        Row: Record "BVX Row";
        Port: XmlPort "BVX Port";
    begin
        Start(1, false);
        Row.Get(1);
        Port.Raise(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Query_Field()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(1, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Query_Filter()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(2, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Qty: 20..30 key=Id asc=true n=2 mo=false get: ld=TQN tot=0 first:2 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Query_Position()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(3, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Query_LoadFields()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(4, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=T id=2 txt=row2 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Query_LoadFieldsSameRow()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(12, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
    end;

    [Test]
    procedure Event_Query_Company()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(5, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Query_Key()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(8, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Qty asc=false n=3 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Query_AutoCalc()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(9, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=row2 tot=200 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=3 txt=row3 tot=300 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=300 first:1 ld=TQN tot=100)');
    end;

    [Test]
    procedure Event_Query_Marks()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(10, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f=Marked: Yes key=Id asc=true n=1 mo=true get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Query_CalcFields()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(11, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=100 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure Event_Query_FilterGroups()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(13, false);
        Row.Get(1);
        Que.Raise(Row, false);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=1 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTemp_Query_Field()
    var
        Row: Record "BVX Row";
        Que: Query "BVX Query";
    begin
        Start(1, false);
        Row.Get(1);
        Que.Raise(Row, true);
        Log.Look('caller', Row);
        Check('A( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=turn1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller( ld=TQN id=1 txt=turn2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0)');
    end;

    [Test]
    procedure EventTempSource_Codeunit_Insert_Stored()
    var
        Taker: Codeunit "BVX Taker";
        TRow: Record "BVX Row" temporary;
    begin
        Start(6, false);
        FillTemp(TRow);
        Taker.Raise(TRow, false);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=11 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=12 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller n=5');
    end;

    [Test]
    procedure EventTempSource_Codeunit_Insert_Temp()
    var
        Taker: Codeunit "BVX Taker";
        TRow: Record "BVX Row" temporary;
    begin
        Start(6, false);
        FillTemp(TRow);
        Taker.Raise(TRow, true);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=11 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=12 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller n=5');
    end;

    [Test]
    procedure EventTempSource_Codeunit_DeleteAll_Stored()
    var
        Taker: Codeunit "BVX Taker";
        TRow: Record "BVX Row" temporary;
    begin
        Start(7, false);
        FillTemp(TRow);
        Taker.Raise(TRow, false);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller n=0');
    end;

    [Test]
    procedure EventTempSource_Codeunit_DeleteAll_Temp()
    var
        Taker: Codeunit "BVX Taker";
        TRow: Record "BVX Row" temporary;
    begin
        Start(7, false);
        FillTemp(TRow);
        Taker.Raise(TRow, true);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller n=0');
    end;

    [Test]
    procedure EventTempSource_Codeunit_Position_Stored()
    var
        Taker: Codeunit "BVX Taker";
        TRow: Record "BVX Row" temporary;
    begin
        Start(3, false);
        FillTemp(TRow);
        Taker.Raise(TRow, false);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=temp3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller n=3');
    end;

    [Test]
    procedure EventTempSource_Codeunit_Position_Temp()
    var
        Taker: Codeunit "BVX Taker";
        TRow: Record "BVX Row" temporary;
    begin
        Start(3, false);
        FillTemp(TRow);
        Taker.Raise(TRow, true);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=3 txt=temp3 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller n=3');
    end;

    [Test]
    procedure EventTempSource_Codeunit_LoadFields_Stored()
    var
        Taker: Codeunit "BVX Taker";
        TRow: Record "BVX Row" temporary;
    begin
        Start(4, false);
        FillTemp(TRow);
        Taker.Raise(TRow, false);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller n=3');
    end;

    [Test]
    procedure EventTempSource_Codeunit_LoadFields_Temp()
    var
        Taker: Codeunit "BVX Taker";
        TRow: Record "BVX Row" temporary;
    begin
        Start(4, false);
        FillTemp(TRow);
        Taker.Raise(TRow, true);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller n=3');
    end;

    [Test]
    procedure EventTempSource_TableExtension_Insert_Stored()
    var
        Other: Record "BVX Row";
        TRow: Record "BVX Row" temporary;
    begin
        Start(6, false);
        FillTemp(TRow);
        Other.RaiseX(TRow, false);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=11 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=12 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller n=5');
    end;

    [Test]
    procedure EventTempSource_TableExtension_Insert_Temp()
    var
        Other: Record "BVX Row";
        TRow: Record "BVX Row" temporary;
    begin
        Start(6, false);
        FillTemp(TRow);
        Other.RaiseX(TRow, true);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=11 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=12 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller n=5');
    end;

    [Test]
    procedure EventTempSource_TableExtension_DeleteAll_Stored()
    var
        Other: Record "BVX Row";
        TRow: Record "BVX Row" temporary;
    begin
        Start(7, false);
        FillTemp(TRow);
        Other.RaiseX(TRow, false);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller n=0');
    end;

    [Test]
    procedure EventTempSource_TableExtension_DeleteAll_Temp()
    var
        Other: Record "BVX Row";
        TRow: Record "BVX Row" temporary;
    begin
        Start(7, false);
        FillTemp(TRow);
        Other.RaiseX(TRow, true);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller n=0');
    end;

    [Test]
    procedure EventTempSource_TableExtension_Position_Stored()
    var
        Other: Record "BVX Row";
        TRow: Record "BVX Row" temporary;
    begin
        Start(3, false);
        FillTemp(TRow);
        Other.RaiseX(TRow, false);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=3 txt=temp3 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller n=3');
    end;

    [Test]
    procedure EventTempSource_TableExtension_Position_Temp()
    var
        Other: Record "BVX Row";
        TRow: Record "BVX Row" temporary;
    begin
        Start(3, false);
        FillTemp(TRow);
        Other.RaiseX(TRow, true);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=3 txt=temp3 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller n=3');
    end;

    [Test]
    procedure EventTempSource_TableExtension_LoadFields_Stored()
    var
        Other: Record "BVX Row";
        TRow: Record "BVX Row" temporary;
    begin
        Start(4, false);
        FillTemp(TRow);
        Other.RaiseX(TRow, false);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) B( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller n=3');
    end;

    [Test]
    procedure EventTempSource_TableExtension_LoadFields_Temp()
    var
        Other: Record "BVX Row";
        TRow: Record "BVX Row" temporary;
    begin
        Start(4, false);
        FillTemp(TRow);
        Other.RaiseX(TRow, true);
        Log.Add('caller n=' + Format(TRow.Count()));
        Check('A( ld=TQN id=1 txt=temp1 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) B( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) C( ld=TQN id=2 txt=temp2 tot=0 f= key=Id asc=true n=0 mo=false get: ld=TQN tot=0 first:3 ld=TQN tot=0) caller n=3');
    end;

    [Test]
    procedure Event_Page_LoadFieldsThirdOnly()
    var
        Row: Record "BVX Row";
        Pag: Page "BVX Page";
    begin
        Start(22, false);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Pag.Raise(Row, false);
        Log.Caller(Row);
        Check('A( ld=T id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) C( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false get: ld=TQN tot=0 first:1 ld=TQN tot=0) caller( ld=TQN id=1 txt=row1 tot=0 f= key=Id asc=true n=3 mo=false)');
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
