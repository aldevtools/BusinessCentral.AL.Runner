// The reports whose OnInitReport a test steers, a report without a data item, and the subscribers of SubscriberTests.al.
codeunit 50305 "SOR Mode"
{
    SingleInstance = true;

    var
        Mode: Text;

    procedure Set(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure One(): Integer
    begin
        exit(1);
    end;

    procedure Get(): Text
    begin
        exit(Mode);
    end;
}

codeunit 50306 "SOR Ready Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure OnReady()
    var
        Log: Codeunit "SOR Log";
    begin
        Log.Add('ready');
    end;
}

enum 50307 "SOR Color"
{
    value(0; Red) { }
    value(1; Blue) { }
}

xmlport 50308 "SOR Taker"
{
    schema
    {
        textelement(Root) { }
    }

    procedure Take(Other: Record "SOR Other"; var RecRef: RecordRef)
    begin
        RecRef.GetTable(Other);
    end;
}

report 50319 "SOR NoItem"
{
    trigger OnInitReport()
    var
        Log: Codeunit "SOR Log";
    begin
        Log.Add('init');
    end;
}

report 50318 "SOR Init"
{
    WordLayout = './src/RxdDeclWord2.docx';
    DefaultLayout = Word;

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('page');
            case Mode.Get() of
                'page error':
                    Error('page init failed');
                'page empty error':
                    Error('');
                'page record error':
                    PageRow.Get(4712);
                'page testfield':
                    PageRow.TestField(Id);
                'page zero':
                    PageRow.Id := 1 div PageRow.Id;
                'page overflow', 'quit, page overflow':
                    PageRow.Id := 2147483647 + Mode.One();
                'page quit':
                    CurrReport.Quit();
            end;
        end;

        var
            PageRow: Record "SOR Row";
            Mode: Codeunit "SOR Mode";
    }

    trigger OnInitReport()
    var
        Row: Record "SOR Row";
        Mode: Codeunit "SOR Mode";
    begin
        Log.Add('init');
        case Mode.Get() of
            'error':
                Error('init failed');
            'empty error':
                Error('');
            'record error':
                Row.Get(4711);
            'zero':
                Row.Id := 1 div (Row.Id);
            'testfield':
                Row.TestField(Id);
            'overflow':
                Row.Id := 2147483647 + Mode.One();
            'quit', 'quit, page overflow':
                CurrReport.Quit();
        end;
    end;

    var
        Log: Codeunit "SOR Log";
}

report 50320 "SOR Init NoPage"
{

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
        }
    }

    trigger OnInitReport()
    var
        Row: Record "SOR Row";
        Mode: Codeunit "SOR Mode";
    begin
        Log.Add('init');
        case Mode.Get() of
            'error':
                Error('init failed');
            'empty error':
                Error('');
            'record error':
                Row.Get(4711);
            'zero':
                Row.Id := 1 div (Row.Id);
            'testfield':
                Row.TestField(Id);
            'overflow':
                Row.Id := 2147483647 + Mode.One();
            'quit', 'quit, page overflow':
                CurrReport.Quit();
        end;
    end;

    var
        Log: Codeunit "SOR Log";
}

report 50330 "SOR Init NoLayout"
{

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('page');
            case Mode.Get() of
                'page error':
                    Error('page init failed');
                'page empty error':
                    Error('');
                'page record error':
                    PageRow.Get(4712);
                'page testfield':
                    PageRow.TestField(Id);
                'page zero':
                    PageRow.Id := 1 div PageRow.Id;
                'page overflow', 'quit, page overflow':
                    PageRow.Id := 2147483647 + Mode.One();
                'page quit':
                    CurrReport.Quit();
            end;
        end;

        var
            PageRow: Record "SOR Row";
            Mode: Codeunit "SOR Mode";
    }

    trigger OnInitReport()
    var
        Row: Record "SOR Row";
        Mode: Codeunit "SOR Mode";
    begin
        Log.Add('init');
        case Mode.Get() of
            'error':
                Error('init failed');
            'empty error':
                Error('');
            'record error':
                Row.Get(4711);
            'zero':
                Row.Id := 1 div (Row.Id);
            'testfield':
                Row.TestField(Id);
            'overflow':
                Row.Id := 2147483647 + Mode.One();
            'quit', 'quit, page overflow':
                CurrReport.Quit();
        end;
    end;

    var
        Log: Codeunit "SOR Log";
}

report 50331 "SOR Init Rdlc"
{
    RDLCLayout = './src/RxdDeclRdlc2.rdl';
    DefaultLayout = RDLC;

    dataset
    {
        dataitem(Row; "SOR Row")
        {
            column(RowId; Id) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('page');
            case Mode.Get() of
                'page error':
                    Error('page init failed');
                'page empty error':
                    Error('');
                'page record error':
                    PageRow.Get(4712);
                'page testfield':
                    PageRow.TestField(Id);
                'page zero':
                    PageRow.Id := 1 div PageRow.Id;
                'page overflow', 'quit, page overflow':
                    PageRow.Id := 2147483647 + Mode.One();
                'page quit':
                    CurrReport.Quit();
            end;
        end;

        var
            PageRow: Record "SOR Row";
            Mode: Codeunit "SOR Mode";
    }

    trigger OnInitReport()
    var
        Row: Record "SOR Row";
        Mode: Codeunit "SOR Mode";
    begin
        Log.Add('init');
        case Mode.Get() of
            'error':
                Error('init failed');
            'empty error':
                Error('');
            'record error':
                Row.Get(4711);
            'zero':
                Row.Id := 1 div (Row.Id);
            'testfield':
                Row.TestField(Id);
            'overflow':
                Row.Id := 2147483647 + Mode.One();
            'quit', 'quit, page overflow':
                CurrReport.Quit();
        end;
    end;

    var
        Log: Codeunit "SOR Log";
}
