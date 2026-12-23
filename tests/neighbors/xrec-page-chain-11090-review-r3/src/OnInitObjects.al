// Table code that a page's OnInit starts writes the view through its xRec or its Rec; OnOpenPage dumps the page's Rec and
// xRec. Review round 6 of al-runner PR 11105 named these cells. A request page's OnInit, at a procedure's first use of the
// report and at the run, is the second entry point.
codeunit 52347 "NB3 OI Log"
{
    SingleInstance = true;

    var
        Lines: TextBuilder;
        Mode: Text;

    procedure Reset(NewMode: Text)
    begin
        Lines.Clear();
        Mode := NewMode;
    end;

    procedure Is(M: Text): Boolean
    begin
        exit(Mode = M);
    end;

    procedure What(): Text
    begin
        exit(Mode.Split(':').Get(2));
    end;

    procedure Via(): Text
    begin
        exit(Mode.Split(':').Get(1));
    end;

    procedure View(var R: Record "NB3 OI Row"): Text
    begin
        exit('[' + R.GetFilters() + '#' + R.CurrentKey() + '#' + Format(R.MarkedOnly()) + ']');
    end;

    procedure Add(Tag: Text; var R: Record "NB3 OI Row"; var X: Record "NB3 OI Row")
    begin
        Lines.Append(Tag + ' r=' + View(R) + ' x=' + View(X) + ' ');
    end;

    procedure AddOne(Tag: Text; var R: Record "NB3 OI Row")
    begin
        Lines.Append(Tag + '=' + View(R) + ' ');
    end;

    procedure Dump(): Text
    begin
        exit(Lines.ToText().TrimEnd());
    end;
}

table 52344 "NB3 OI Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; K; Text[50])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB3 OI Log";
            begin
                if Log.Is('validate:setrange') then
                    xRec.SetRange(K, 'K');
            end;
        }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
        key(K2; K) { }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB3 OI Log";
    begin
        if Log.Is('insert:setrange') then
            xRec.SetRange(K, 'K');
    end;

    procedure ViaX(What: Text)
    begin
        case What of
            'setrange':
                xRec.SetRange(K, 'K');
            'setkey':
                xRec.SetCurrentKey(K);
            'marked':
                xRec.MarkedOnly(true);
        end;
    end;

    procedure ViaR(What: Text)
    begin
        case What of
            'setrange':
                Rec.SetRange(K, 'K');
            'setkey':
                Rec.SetCurrentKey(K);
            'marked':
                Rec.MarkedOnly(true);
        end;
    end;
}

page 52345 "NB3 OI Card"
{
    PageType = Card;
    SourceTable = "NB3 OI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(CodeF; Rec.Code) { ApplicationArea = All; }
            field(KF; Rec.K) { ApplicationArea = All; }
        }
    }

    trigger OnInit()
    var
        Log: Codeunit "NB3 OI Log";
        T: Record "NB3 OI Row";
    begin
        case Log.Via() of
            'x':
                Rec.ViaX(Log.What());
            'r':
                Rec.ViaR(Log.What());
            'insert':
                begin
                    Rec.Code := 'NEW';
                    Rec.Insert(true);
                end;
            'validate':
                Rec.Validate(K, 'V');
            'varx':
                begin
                    T.ViaX(Log.What());
                    Log.AddOne('var', T);
                end;
        end;
        Log.Add('init', Rec, xRec);
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 OI Log";
    begin
        Log.Add('open', Rec, xRec);
    end;
}

report 52346 "NB3 OI Rep"
{
    ProcessingOnly = true;
    ApplicationArea = All;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB3 OI Row";

        layout
        {
            area(Content)
            {
                field(KF; Rec.K) { ApplicationArea = All; }
            }
        }

        trigger OnInit()
        var
            Log: Codeunit "NB3 OI Log";
        begin
            case Log.Via() of
                'rpr':
                    Rec.SetRange(K, 'K');
                'rpx':
                    xRec.SetRange(K, 'K');
                'rpprocx':
                    Rec.ViaX('setrange');
            end;
            Log.Add('init', Rec, xRec);
        end;

        trigger OnOpenPage()
        var
            Log: Codeunit "NB3 OI Log";
        begin
            Log.Add('open', Rec, xRec);
        end;
    }

    var
        Touched: Boolean;

    procedure Touch()
    begin
        Touched := true;
    end;
}
