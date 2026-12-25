codeunit 50136 "BVL Load Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Codeunit "BVL Expected";
        Log: Codeunit "BVL Log";

    [Test]
    procedure Load_Ask_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_Ask_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskThenGet_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.Get(1);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskThenGet_Stored', Log.All());
    end;

    [Test]
    procedure Load_GetThenAsk_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.Get(1);
        Row.SetLoadFields(Qty);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_GetThenAsk_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskThenFindNext_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.FindSet();
        Row.Next();
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskThenFindNext_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskFiltered_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskFiltered_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskFilteredThenGet_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        Row.Get(1);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskFilteredThenGet_Stored', Log.All());
    end;

    [Test]
    procedure Load_GetThenAskFiltered_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.Get(1);
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_GetThenAskFiltered_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskGroup2Filter_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.FilterGroup(2);
        Row.SetRange(Id, 1, 3);
        Row.FilterGroup(0);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskGroup2Filter_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskKey_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetCurrentKey(Qty, Cat);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskKey_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskKeyThenFind_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetCurrentKey(Qty, Cat);
        Row.FindFirst();
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskKeyThenFind_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskDescending_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.Ascending(false);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskDescending_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskAutoCalc_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetAutoCalcFields(Total);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskAutoCalc_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskAutoCalcThenGet_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskAutoCalcThenGet_Stored', Log.All());
    end;

    [Test]
    procedure Load_AskMarked_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.Get(1);
        Row.Mark(true);
        Row.SetLoadFields(Qty);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskMarked_Stored', Log.All());
    end;

    [Test]
    procedure Load_Ask_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_Ask_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskThenGet_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.Get(1);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskThenGet_Temporary', Log.All());
    end;

    [Test]
    procedure Load_GetThenAsk_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.Get(1);
        Row.SetLoadFields(Qty);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_GetThenAsk_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskThenFindNext_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.FindSet();
        Row.Next();
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskThenFindNext_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskFiltered_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskFiltered_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskFilteredThenGet_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        Row.Get(1);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskFilteredThenGet_Temporary', Log.All());
    end;

    [Test]
    procedure Load_GetThenAskFiltered_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.Get(1);
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_GetThenAskFiltered_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskGroup2Filter_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.FilterGroup(2);
        Row.SetRange(Id, 1, 3);
        Row.FilterGroup(0);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskGroup2Filter_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskKey_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetCurrentKey(Qty, Cat);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskKey_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskKeyThenFind_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetCurrentKey(Qty, Cat);
        Row.FindFirst();
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskKeyThenFind_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskDescending_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.Ascending(false);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskDescending_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskAutoCalc_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetAutoCalcFields(Total);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskAutoCalc_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskAutoCalcThenGet_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetLoadFields(Qty);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskAutoCalcThenGet_Temporary', Log.All());
    end;

    [Test]
    procedure Load_AskMarked_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.Get(1);
        Row.Mark(true);
        Row.SetLoadFields(Qty);
        Log.Start(0, true);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        Log.Part();
        Log.SetMode(1);
        Log.At('cu');
        Taker.TakeLoad(Row);
        Log.At('ifc');
        Take.TakeLoad(Row);
        Log.At('tab');
        Other.TakeLoad(Row);
        Log.At('rep');
        Rep.TakeLoad(Row);
        Log.At('pag');
        Pag.TakeLoad(Row);
        // The caller keeps its request.
        Log.Part();
        Log.At('own');
        Row.Get(3);
        Log.Add(Format(Row.AreFieldsLoaded(Row.Txt)));
        Want.Check('Load_AskMarked_Temporary', Log.All());
    end;

    /// The rows by Id 1 2 3; by Txt 2 3 1; by Qty 3 1 2; by Cat 2 1 3.
    local procedure Fill(var Row: Record "BVL Row")
    begin
        Row.DeleteAll();
        FillOne(Row, 1, 'c', 20, 2);
        FillOne(Row, 2, 'a', 30, 1);
        FillOne(Row, 3, 'b', 10, 3);
        Clear(Row);
    end;

    local procedure FillOne(var Row: Record "BVL Row"; Id: Integer; Txt: Text[30]; Qty: Integer; Cat: Integer)
    begin
        Row.Init();
        Row.Id := Id;
        Row.Txt := Txt;
        Row.Qty := Qty;
        Row.Cat := Cat;
        Row.Insert();
    end;
}

codeunit 50137 "BVL Key Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Codeunit "BVL Expected";
        Log: Codeunit "BVL Log";

    [Test]
    procedure Key_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('Key_Stored', Log.All());
    end;

    [Test]
    procedure KeyFiltered_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetFilter(Txt, 'a|c');
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyFiltered_Stored', Log.All());
    end;

    [Test]
    procedure KeyIdFilter_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyIdFilter_Stored', Log.All());
    end;

    [Test]
    procedure KeyOtherFilter_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Qty, 10, 20);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyOtherFilter_Stored', Log.All());
    end;

    [Test]
    procedure KeyTwoFilters_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Qty, 10, 20);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyTwoFilters_Stored', Log.All());
    end;

    [Test]
    procedure KeyGroup2Filter_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.FilterGroup(2);
        Row.SetRange(Id, 1, 2);
        Row.FilterGroup(0);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyGroup2Filter_Stored', Log.All());
    end;

    [Test]
    procedure KeyGroup4Filter_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.FilterGroup(4);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyGroup4Filter_Stored', Log.All());
    end;

    [Test]
    procedure KeyDescending_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.Ascending(false);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyDescending_Stored', Log.All());
    end;

    [Test]
    procedure KeyFieldDescending_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetAscending(Txt, false);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyFieldDescending_Stored', Log.All());
    end;

    [Test]
    procedure KeyOnKeyField_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Cat);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyOnKeyField_Stored', Log.All());
    end;

    [Test]
    procedure KeyOnKeyFieldFiltered_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Cat);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyOnKeyFieldFiltered_Stored', Log.All());
    end;

    [Test]
    procedure KeyTwoFields_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt, Qty);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyTwoFields_Stored', Log.All());
    end;

    [Test]
    procedure KeyTwoFieldsFiltered_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt, Qty);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyTwoFieldsFiltered_Stored', Log.All());
    end;

    [Test]
    procedure KeyMarkedOnly_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyMarkedOnly_Stored', Log.All());
    end;

    [Test]
    procedure KeyThenFind_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.FindFirst();
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyThenFind_Stored', Log.All());
    end;

    [Test]
    procedure KeyFilteredThenFind_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        Row.FindFirst();
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyFilteredThenFind_Stored', Log.All());
    end;

    [Test]
    procedure KeyAsk_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetLoadFields(Qty);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyAsk_Stored', Log.All());
    end;

    [Test]
    procedure KeyAskThenFind_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetLoadFields(Qty);
        Row.FindFirst();
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyAskThenFind_Stored', Log.All());
    end;

    [Test]
    procedure KeyAutoCalc_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetAutoCalcFields(Total);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyAutoCalc_Stored', Log.All());
    end;

    [Test]
    procedure KeyUpdLock_Stored()
    var
        Row: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.ReadIsolation := IsolationLevel::UpdLock;
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyUpdLock_Stored', Log.All());
    end;

    [Test]
    procedure Key_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('Key_Temporary', Log.All());
    end;

    [Test]
    procedure KeyFiltered_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetFilter(Txt, 'a|c');
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyFiltered_Temporary', Log.All());
    end;

    [Test]
    procedure KeyIdFilter_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyIdFilter_Temporary', Log.All());
    end;

    [Test]
    procedure KeyOtherFilter_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Qty, 10, 20);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyOtherFilter_Temporary', Log.All());
    end;

    [Test]
    procedure KeyTwoFilters_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Qty, 10, 20);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyTwoFilters_Temporary', Log.All());
    end;

    [Test]
    procedure KeyGroup2Filter_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.FilterGroup(2);
        Row.SetRange(Id, 1, 2);
        Row.FilterGroup(0);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyGroup2Filter_Temporary', Log.All());
    end;

    [Test]
    procedure KeyGroup4Filter_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.FilterGroup(4);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyGroup4Filter_Temporary', Log.All());
    end;

    [Test]
    procedure KeyDescending_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.Ascending(false);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyDescending_Temporary', Log.All());
    end;

    [Test]
    procedure KeyFieldDescending_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetAscending(Txt, false);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyFieldDescending_Temporary', Log.All());
    end;

    [Test]
    procedure KeyOnKeyField_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Cat);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyOnKeyField_Temporary', Log.All());
    end;

    [Test]
    procedure KeyOnKeyFieldFiltered_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Cat);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyOnKeyFieldFiltered_Temporary', Log.All());
    end;

    [Test]
    procedure KeyTwoFields_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt, Qty);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyTwoFields_Temporary', Log.All());
    end;

    [Test]
    procedure KeyTwoFieldsFiltered_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt, Qty);
        Row.SetRange(Id, 1, 2);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyTwoFieldsFiltered_Temporary', Log.All());
    end;

    [Test]
    procedure KeyMarkedOnly_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyMarkedOnly_Temporary', Log.All());
    end;

    [Test]
    procedure KeyThenFind_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.FindFirst();
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyThenFind_Temporary', Log.All());
    end;

    [Test]
    procedure KeyFilteredThenFind_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        Row.FindFirst();
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyFilteredThenFind_Temporary', Log.All());
    end;

    [Test]
    procedure KeyAsk_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetLoadFields(Qty);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyAsk_Temporary', Log.All());
    end;

    [Test]
    procedure KeyAskThenFind_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetLoadFields(Qty);
        Row.FindFirst();
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyAskThenFind_Temporary', Log.All());
    end;

    [Test]
    procedure KeyAutoCalc_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.SetAutoCalcFields(Total);
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyAutoCalc_Temporary', Log.All());
    end;

    [Test]
    procedure KeyUpdLock_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Fill(Stored);
        Fill(Row);
        Take := Taker;
        Row.SetCurrentKey(Txt);
        Row.ReadIsolation := IsolationLevel::UpdLock;
        Log.Start(0, false);
        Log.At('cu');
        Taker.TakeLook(Row);
        Log.At('ifc');
        Take.TakeLook(Row);
        Log.At('tab');
        Other.TakeLook(Row);
        Log.At('rep');
        Rep.TakeLook(Row);
        Log.At('pag');
        Pag.TakeLook(Row);
        Want.Check('KeyUpdLock_Temporary', Log.All());
    end;

    /// The rows by Id 1 2 3; by Txt 2 3 1; by Qty 3 1 2; by Cat 2 1 3.
    local procedure Fill(var Row: Record "BVL Row")
    begin
        Row.DeleteAll();
        FillOne(Row, 1, 'c', 20, 2);
        FillOne(Row, 2, 'a', 30, 1);
        FillOne(Row, 3, 'b', 10, 3);
        Clear(Row);
    end;

    local procedure FillOne(var Row: Record "BVL Row"; Id: Integer; Txt: Text[30]; Qty: Integer; Cat: Integer)
    begin
        Row.Init();
        Row.Id := Id;
        Row.Txt := Txt;
        Row.Qty := Qty;
        Row.Cat := Cat;
        Row.Insert();
    end;
}

codeunit 50138 "BVL Caller Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Codeunit "BVL Expected";
        Log: Codeunit "BVL Log";

    [Test]
    procedure FromCodeunit_Load_Stored()
    var
        Row: Record "BVL Row";
        From: Codeunit "BVL Hander";
    begin
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromCodeunit_Load_Stored', Log.All());
    end;

    [Test]
    procedure FromCodeunit_Key_Stored()
    var
        Row: Record "BVL Row";
        From: Codeunit "BVL Hander";
    begin
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromCodeunit_Key_Stored', Log.All());
    end;

    [Test]
    procedure FromOwnTable_Load_Stored()
    var
        Row: Record "BVL Row";
        From: Record "BVL Row";
    begin
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromOwnTable_Load_Stored', Log.All());
    end;

    [Test]
    procedure FromOwnTable_Key_Stored()
    var
        Row: Record "BVL Row";
        From: Record "BVL Row";
    begin
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromOwnTable_Key_Stored', Log.All());
    end;

    [Test]
    procedure FromOtherTable_Load_Stored()
    var
        Row: Record "BVL Row";
        From: Record "BVL Other";
    begin
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromOtherTable_Load_Stored', Log.All());
    end;

    [Test]
    procedure FromOtherTable_Key_Stored()
    var
        Row: Record "BVL Row";
        From: Record "BVL Other";
    begin
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromOtherTable_Key_Stored', Log.All());
    end;

    [Test]
    procedure FromPage_Load_Stored()
    var
        Row: Record "BVL Row";
        From: Page "BVL Page";
    begin
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromPage_Load_Stored', Log.All());
    end;

    [Test]
    procedure FromPage_Key_Stored()
    var
        Row: Record "BVL Row";
        From: Page "BVL Page";
    begin
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromPage_Key_Stored', Log.All());
    end;

    [Test]
    procedure FromReport_Load_Stored()
    var
        Row: Record "BVL Row";
        From: Report "BVL Report";
    begin
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromReport_Load_Stored', Log.All());
    end;

    [Test]
    procedure FromReport_Key_Stored()
    var
        Row: Record "BVL Row";
        From: Report "BVL Report";
    begin
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Clear(Row);
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromReport_Key_Stored', Log.All());
    end;

    [Test]
    procedure FromCodeunit_Load_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Codeunit "BVL Hander";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromCodeunit_Load_Temporary', Log.All());
    end;

    [Test]
    procedure FromCodeunit_Key_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Codeunit "BVL Hander";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromCodeunit_Key_Temporary', Log.All());
    end;

    [Test]
    procedure FromOwnTable_Load_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Record "BVL Row";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromOwnTable_Load_Temporary', Log.All());
    end;

    [Test]
    procedure FromOwnTable_Key_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Record "BVL Row";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromOwnTable_Key_Temporary', Log.All());
    end;

    [Test]
    procedure FromOtherTable_Load_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Record "BVL Other";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromOtherTable_Load_Temporary', Log.All());
    end;

    [Test]
    procedure FromOtherTable_Key_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Record "BVL Other";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromOtherTable_Key_Temporary', Log.All());
    end;

    [Test]
    procedure FromPage_Load_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Page "BVL Page";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromPage_Load_Temporary', Log.All());
    end;

    [Test]
    procedure FromPage_Key_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Page "BVL Page";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromPage_Key_Temporary', Log.All());
    end;

    [Test]
    procedure FromReport_Load_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Report "BVL Report";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, true);
        Row.SetLoadFields(Qty);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.Get(1);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetLoadFields(Qty);
        Row.SetRange(Id, 1, 3);
        From.Hand(Row);
        Want.Check('FromReport_Load_Temporary', Log.All());
    end;

    [Test]
    procedure FromReport_Key_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        From: Report "BVL Report";
    begin
        Fill(Stored);
        Fill(Row);
        Log.Start(0, false);
        Row.SetCurrentKey(Txt);
        From.Hand(Row);
        Log.Part();
        Row.Reset();
        Row.SetLoadFields();
        Row.Init();
        Row.Id := 0;
        Row.SetCurrentKey(Txt);
        Row.SetRange(Id, 1, 2);
        From.Hand(Row);
        Want.Check('FromReport_Key_Temporary', Log.All());
    end;

    /// The rows by Id 1 2 3; by Txt 2 3 1; by Qty 3 1 2; by Cat 2 1 3.
    local procedure Fill(var Row: Record "BVL Row")
    begin
        Row.DeleteAll();
        FillOne(Row, 1, 'c', 20, 2);
        FillOne(Row, 2, 'a', 30, 1);
        FillOne(Row, 3, 'b', 10, 3);
        Clear(Row);
    end;

    local procedure FillOne(var Row: Record "BVL Row"; Id: Integer; Txt: Text[30]; Qty: Integer; Cat: Integer)
    begin
        Row.Init();
        Row.Id := Id;
        Row.Txt := Txt;
        Row.Qty := Qty;
        Row.Cat := Cat;
        Row.Insert();
    end;
}

codeunit 50139 "BVL Event Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Want: Codeunit "BVL Expected";
        Log: Codeunit "BVL Log";

    [Test]
    procedure Event_NoChange_Stored()
    var
        Row: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Row);
        Row.Get(1);
        Log.Start(5, true);
        Events.Raise(Row);
        Want.Check('Event_NoChange_Stored', Log.All());
    end;

    [Test]
    procedure Event_NoChangeOfPartialRow_Stored()
    var
        Row: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        Log.Start(5, true);
        Events.Raise(Row);
        Want.Check('Event_NoChangeOfPartialRow_Stored', Log.All());
    end;

    [Test]
    procedure Event_AskThenGet_Stored()
    var
        Row: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Row);
        Row.Get(1);
        Log.Start(1, true);
        Events.Raise(Row);
        Want.Check('Event_AskThenGet_Stored', Log.All());
    end;

    [Test]
    procedure Event_FullGet_Stored()
    var
        Row: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        Log.Start(2, true);
        Events.Raise(Row);
        Want.Check('Event_FullGet_Stored', Log.All());
    end;

    [Test]
    procedure Event_LoadFields_Stored()
    var
        Row: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        Log.Start(3, true);
        Events.Raise(Row);
        Want.Check('Event_LoadFields_Stored', Log.All());
    end;

    [Test]
    procedure Event_Ask_Stored()
    var
        Row: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Row);
        Row.Get(1);
        Log.Start(4, true);
        Events.Raise(Row);
        Want.Check('Event_Ask_Stored', Log.All());
    end;

    [Test]
    procedure Event_NoChange_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Stored);
        Fill(Row);
        Row.Get(1);
        Log.Start(5, true);
        Events.Raise(Row);
        Want.Check('Event_NoChange_Temporary', Log.All());
    end;

    [Test]
    procedure Event_NoChangeOfPartialRow_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Stored);
        Fill(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        Log.Start(5, true);
        Events.Raise(Row);
        Want.Check('Event_NoChangeOfPartialRow_Temporary', Log.All());
    end;

    [Test]
    procedure Event_AskThenGet_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Stored);
        Fill(Row);
        Row.Get(1);
        Log.Start(1, true);
        Events.Raise(Row);
        Want.Check('Event_AskThenGet_Temporary', Log.All());
    end;

    [Test]
    procedure Event_FullGet_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Stored);
        Fill(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        Log.Start(2, true);
        Events.Raise(Row);
        Want.Check('Event_FullGet_Temporary', Log.All());
    end;

    [Test]
    procedure Event_LoadFields_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Stored);
        Fill(Row);
        Row.SetLoadFields(Qty);
        Row.Get(1);
        Log.Start(3, true);
        Events.Raise(Row);
        Want.Check('Event_LoadFields_Temporary', Log.All());
    end;

    [Test]
    procedure Event_Ask_Temporary()
    var
        Row: Record "BVL Row" temporary;
        Stored: Record "BVL Row";
        Events: Codeunit "BVL Events";
    begin
        Fill(Stored);
        Fill(Row);
        Row.Get(1);
        Log.Start(4, true);
        Events.Raise(Row);
        Want.Check('Event_Ask_Temporary', Log.All());
    end;

    /// The rows by Id 1 2 3; by Txt 2 3 1; by Qty 3 1 2; by Cat 2 1 3.
    local procedure Fill(var Row: Record "BVL Row")
    begin
        Row.DeleteAll();
        FillOne(Row, 1, 'c', 20, 2);
        FillOne(Row, 2, 'a', 30, 1);
        FillOne(Row, 3, 'b', 10, 3);
        Clear(Row);
    end;

    local procedure FillOne(var Row: Record "BVL Row"; Id: Integer; Txt: Text[30]; Qty: Integer; Cat: Integer)
    begin
        Row.Init();
        Row.Id := Id;
        Row.Txt := Txt;
        Row.Qty := Qty;
        Row.Cat := Cat;
        Row.Insert();
    end;
}

/// What Business Central shows for each test.
codeunit 50140 "BVL Expected"
{
    procedure Check(Name: Text; Actual: Text)
    begin
        if Actual <> Expect(Name) then
            Error('OBS %1', Actual);
    end;

    local procedure Expect(Name: Text): Text
    begin
        case Name of
            'Load_Ask_Stored',
            'Load_AskThenGet_Stored',
            'Load_AskThenFindNext_Stored',
            'Load_AskFiltered_Stored',
            'Load_AskFilteredThenGet_Stored',
            'Load_AskGroup2Filter_Stored',
            'Load_AskKey_Stored',
            'Load_AskKeyThenFind_Stored',
            'Load_AskDescending_Stored',
            'Load_AskAutoCalc_Stored',
            'Load_AskAutoCalcThenGet_Stored':
                exit('cu:[h- g+ f+ n+ a] ifc= tab= rep= pag= | cu:[h- f+ n+ g+ a] ifc= tab= rep= pag= | own:No');
            'Load_GetThenAsk_Stored',
            'Load_GetThenAskFiltered_Stored',
            'Load_AskMarked_Stored':
                exit('cu:[h+ g+ f+ n+ a] ifc= tab= rep= pag= | cu:[h+ f+ n+ g+ a] ifc= tab= rep= pag= | own:No');
            'Load_Ask_Temporary',
            'Load_AskFiltered_Temporary',
            'Load_AskGroup2Filter_Temporary',
            'Load_AskKey_Temporary',
            'Load_AskDescending_Temporary',
            'Load_AskAutoCalc_Temporary':
                exit('cu:[h- g+ f+ n+ a] ifc= tab= rep= pag= | cu:[h- f+ n+ g+ a] ifc= tab= rep= pag= | own:Yes');
            'Load_AskThenGet_Temporary',
            'Load_GetThenAsk_Temporary',
            'Load_AskThenFindNext_Temporary',
            'Load_AskFilteredThenGet_Temporary',
            'Load_GetThenAskFiltered_Temporary',
            'Load_AskKeyThenFind_Temporary',
            'Load_AskAutoCalcThenGet_Temporary',
            'Load_AskMarked_Temporary':
                exit('cu:[h+ g+ f+ n+ a] ifc= tab= rep= pag= | cu:[h+ f+ n+ g+ a] ifc= tab= rep= pag= | own:Yes');
            'Key_Stored',
            'KeyFiltered_Stored',
            'KeyIdFilter_Stored',
            'KeyOtherFilter_Stored',
            'KeyTwoFilters_Stored',
            'KeyGroup2Filter_Stored',
            'KeyGroup4Filter_Stored',
            'KeyDescending_Stored',
            'KeyFieldDescending_Stored',
            'KeyOnKeyField_Stored',
            'KeyOnKeyFieldFiltered_Stored',
            'KeyTwoFields_Stored',
            'KeyTwoFieldsFiltered_Stored',
            'KeyAsk_Stored',
            'KeyAutoCalc_Stored',
            'KeyUpdLock_Stored',
            'Key_Temporary',
            'KeyFiltered_Temporary',
            'KeyIdFilter_Temporary',
            'KeyOtherFilter_Temporary',
            'KeyTwoFilters_Temporary',
            'KeyGroup2Filter_Temporary',
            'KeyGroup4Filter_Temporary',
            'KeyDescending_Temporary',
            'KeyFieldDescending_Temporary',
            'KeyOnKeyField_Temporary',
            'KeyOnKeyFieldFiltered_Temporary',
            'KeyTwoFields_Temporary',
            'KeyTwoFieldsFiltered_Temporary',
            'KeyAsk_Temporary',
            'KeyAutoCalc_Temporary',
            'KeyUpdLock_Temporary':
                exit('cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld- rows=123+] ifc= tab= rep= pag=');
            'KeyMarkedOnly_Stored',
            'KeyMarkedOnly_Temporary':
                exit('cu:[id=1 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld+ rows=123+] ifc= tab= rep= pag=');
            'KeyThenFind_Stored',
            'KeyFilteredThenFind_Stored',
            'KeyAskThenFind_Stored',
            'KeyThenFind_Temporary',
            'KeyFilteredThenFind_Temporary',
            'KeyAskThenFind_Temporary':
                exit('cu:[id=2 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld+ rows=123+] ifc= tab= rep= pag=');
            'FromCodeunit_Load_Stored',
            'FromOwnTable_Load_Stored',
            'FromOtherTable_Load_Stored',
            'FromPage_Load_Stored':
                exit('cu:[h- g+ f+ n+ a] ifc= tab= rep= pag= | cu:[h- g+ f+ n+ a] ifc= tab= rep= pag= | cu:[h- g+ f+ n+ a] ifc= tab= rep= pag=');
            'FromCodeunit_Key_Stored',
            'FromOwnTable_Key_Stored',
            'FromOtherTable_Key_Stored',
            'FromPage_Key_Stored':
                exit('cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld- rows=123+] ifc= tab= rep= pag= | cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld- rows=123+] ifc= tab= rep= pag=');
            'FromReport_Load_Stored':
                exit('cu:[h- g+ f+ n+ a] tab= rep= pag= | cu:[h- g+ f+ n+ a] tab= rep= pag= | cu:[h- g+ f+ n+ a] tab= rep= pag=');
            'FromReport_Key_Stored':
                exit('cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld- rows=123+] tab= rep= pag= | cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld- rows=123+] tab= rep= pag=');
            'FromCodeunit_Load_Temporary',
            'FromOwnTable_Load_Temporary',
            'FromOtherTable_Load_Temporary',
            'FromPage_Load_Temporary':
                exit('cu:[h- g+ f+ n+ a] ifc= tab= rep= pag= | cu:[h+ g+ f+ n+ a] ifc= tab= rep= pag= | cu:[h+ g+ f+ n+ a] ifc= tab= rep= pag=');
            'FromCodeunit_Key_Temporary',
            'FromOwnTable_Key_Temporary',
            'FromOtherTable_Key_Temporary',
            'FromPage_Key_Temporary':
                exit('cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld- rows=123+] ifc= tab= rep= pag= | cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld+ rows=123+] ifc= tab= rep= pag=');
            'FromReport_Load_Temporary':
                exit('cu:[h- g+ f+ n+ a] tab= rep= pag= | cu:[h+ g+ f+ n+ a] tab= rep= pag= | cu:[h+ g+ f+ n+ a] tab= rep= pag=');
            'FromReport_Key_Temporary':
                exit('cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld- rows=123+] tab= rep= pag= | cu:[id=0 tmp=No grp=0 key=Id asc=Yes mo=No mk=No iso=Default f0={} f2={} f4={} ld+ rows=123+] tab= rep= pag=');
            'Event_NoChange_Stored',
            'Event_Ask_Stored',
            'Event_NoChange_Temporary',
            'Event_NoChangeOfPartialRow_Temporary',
            'Event_FullGet_Temporary',
            'Event_LoadFields_Temporary',
            'Event_Ask_Temporary':
                exit('A:+ B:[h+ f+ n+ a]');
            'Event_NoChangeOfPartialRow_Stored':
                exit('A:- B:[h- f+ n+ a]');
            'Event_AskThenGet_Stored',
            'Event_AskThenGet_Temporary':
                exit('A:+ B:[h+ f+ n+ g+ a]');
            'Event_FullGet_Stored',
            'Event_LoadFields_Stored':
                exit('A:- B:[h+ f+ n+ a]');
        end;
    end;
}
