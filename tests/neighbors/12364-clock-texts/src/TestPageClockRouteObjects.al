// The objects of "CTX Clock Route Tests" (TestPageClockRoute.al): one table with a Date, a Time and a DateTime field that log in OnValidate,
// and the places a Time or DateTime control can sit: a card, a list repeater, a ListPart repeater, a report request page, page variables.
// Every control has an OnLookup trigger that returns the text the test put into the log codeunit. The log is used by that test codeunit only.

codeunit 94270 "CTX Clock Route Log"
{
    SingleInstance = true;

    var
        Seen: Text;
        LookupText: Text;

    procedure Reset(NewLookupText: Text)
    begin
        Seen := '';
        LookupText := NewLookupText;
    end;

    procedure Add(Value: Text)
    begin
        Seen += '[' + Value + ']';
    end;

    procedure Get(): Text
    begin
        exit(Seen);
    end;

    procedure Lookup(): Text
    begin
        exit(LookupText);
    end;

    procedure ShowD(D: Date): Text
    begin
        if D = 0D then
            exit('0D');
        exit(Format(D, 0, '<Year4>-<Month,2>-<Day,2>'));
    end;

    procedure Show(T: Time): Text
    begin
        if T = 0T then
            exit('0T');
        exit(Format(T, 0, '<Hours24,2>:<Minutes,2>:<Seconds,2><Second dec.>'));
    end;

    procedure ShowDT(DT: DateTime): Text
    begin
        if DT = 0DT then
            exit('0DT');
        exit(ShowD(DT2Date(DT)) + ' ' + Show(DT2Time(DT)));
    end;
}

table 94271 "CTX Clock Route"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; T; Time)
        {
            trigger OnValidate()
            var
                Log: Codeunit "CTX Clock Route Log";
            begin
                Log.Add(Log.Show(T));
            end;
        }
        field(3; DT; DateTime)
        {
            trigger OnValidate()
            var
                Log: Codeunit "CTX Clock Route Log";
            begin
                Log.Add(Log.ShowDT(DT));
            end;
        }
        field(4; D; Date)
        {
            trigger OnValidate()
            var
                Log: Codeunit "CTX Clock Route Log";
            begin
                Log.Add(Log.ShowD(D));
            end;
        }
    }
    keys
    {
        key(PK; "Code") { }
    }
}

page 94272 "CTX Clock Route Card"
{
    PageType = Card;
    SourceTable = "CTX Clock Route";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(T; Rec.T)
            {
                ApplicationArea = All;

                trigger OnLookup(var Text: Text): Boolean
                var
                    Log: Codeunit "CTX Clock Route Log";
                begin
                    Text := Log.Lookup();
                    exit(true);
                end;
            }
            field(DT; Rec.DT)
            {
                ApplicationArea = All;

                trigger OnLookup(var Text: Text): Boolean
                var
                    Log: Codeunit "CTX Clock Route Log";
                begin
                    Text := Log.Lookup();
                    exit(true);
                end;
            }
        }
    }
}

page 94273 "CTX Clock Route List"
{
    PageType = List;
    SourceTable = "CTX Clock Route";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(T; Rec.T)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "CTX Clock Route Log";
                    begin
                        Text := Log.Lookup();
                        exit(true);
                    end;
                }
                field(DT; Rec.DT)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "CTX Clock Route Log";
                    begin
                        Text := Log.Lookup();
                        exit(true);
                    end;
                }
            }
        }
    }
}

page 94274 "CTX Clock Route Part"
{
    PageType = ListPart;
    SourceTable = "CTX Clock Route";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(T; Rec.T)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "CTX Clock Route Log";
                    begin
                        Text := Log.Lookup();
                        exit(true);
                    end;
                }
                field(DT; Rec.DT)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "CTX Clock Route Log";
                    begin
                        Text := Log.Lookup();
                        exit(true);
                    end;
                }
            }
        }
    }
}

page 94275 "CTX Clock Route Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Sub; "CTX Clock Route Part") { ApplicationArea = All; }
        }
    }
}

page 94276 "CTX Clock Route Vars"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(GT; GT)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    Log: Codeunit "CTX Clock Route Log";
                begin
                    Log.Add(Log.Show(GT));
                end;

                trigger OnLookup(var Text: Text): Boolean
                var
                    Log: Codeunit "CTX Clock Route Log";
                begin
                    Text := Log.Lookup();
                    exit(true);
                end;
            }
            field(GDT; GDT)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    Log: Codeunit "CTX Clock Route Log";
                begin
                    Log.Add(Log.ShowDT(GDT));
                end;

                trigger OnLookup(var Text: Text): Boolean
                var
                    Log: Codeunit "CTX Clock Route Log";
                begin
                    Text := Log.Lookup();
                    exit(true);
                end;
            }
        }
    }

    var
        GT: Time;
        GDT: DateTime;
}

report 94277 "CTX Clock Route Request"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(GT; GT)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "CTX Clock Route Log";
                    begin
                        Log.Add(Log.Show(GT));
                    end;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "CTX Clock Route Log";
                    begin
                        Text := Log.Lookup();
                        exit(true);
                    end;
                }
                field(GDT; GDT)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "CTX Clock Route Log";
                    begin
                        Log.Add(Log.ShowDT(GDT));
                    end;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "CTX Clock Route Log";
                    begin
                        Text := Log.Lookup();
                        exit(true);
                    end;
                }
            }
        }
    }

    var
        GT: Time;
        GDT: DateTime;
}
