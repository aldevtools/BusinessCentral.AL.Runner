table 50130 "Z Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; A; Text[10]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
        key(AK; A) { }
    }

    trigger OnInsert()
    var
        Mode: Codeunit "Z Mode";
        Act: Text;
    begin
        Mode.At('TI', Act);
        case Act of
            'CLR':
                Clear(xRec);
            'PROC':
                xRec.ClearMe();
            'TWICE':
                begin
                    Clear(xRec);
                    Rec.SetRange(K, 'K1', 'K2');
                    Clear(xRec);
                end;
        end;
        Mode.Put('[TI x=' + xRec.GetFilters() + '/' + xRec.CurrentKey() + '/' + xRec.K + ' r=' + Rec.GetFilters() + '/' + Rec.CurrentKey() + '/' + Rec.K + ']');
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "Z Mode";
        Act: Text;
    begin
        Mode.At('TD', Act);
        case Act of
            'CLR':
                Clear(xRec);
            'PROC':
                xRec.ClearMe();
            'TWICE':
                begin
                    Clear(xRec);
                    Rec.SetRange(K, 'K1', 'K2');
                    Clear(xRec);
                end;
        end;
        Mode.Put('[TD x=' + xRec.GetFilters() + '/' + xRec.CurrentKey() + '/' + xRec.K + ' r=' + Rec.GetFilters() + '/' + Rec.CurrentKey() + '/' + Rec.K + ']');
    end;

    procedure ClearMe()
    begin
        Clear(Rec);
    end;
}

tableextension 50131 "Z Row Ext" extends "Z Row"
{
    trigger OnBeforeInsert()
    var
        Mode: Codeunit "Z Mode";
        Act: Text;
    begin
        Mode.At('BI', Act);
        case Act of
            'CLR':
                Clear(xRec);
            'PROC':
                xRec.ClearMe();
            'TWICE':
                begin
                    Clear(xRec);
                    Rec.SetRange(K, 'K1', 'K2');
                    Clear(xRec);
                end;
        end;
        Mode.Put('[BI x=' + xRec.GetFilters() + '/' + xRec.CurrentKey() + '/' + xRec.K + ' r=' + Rec.GetFilters() + '/' + Rec.CurrentKey() + '/' + Rec.K + ']');
    end;

    trigger OnInsert()
    var
        Mode: Codeunit "Z Mode";
        Act: Text;
    begin
        Mode.At('I', Act);
        case Act of
            'CLR':
                Clear(xRec);
            'PROC':
                xRec.ClearMe();
            'TWICE':
                begin
                    Clear(xRec);
                    Rec.SetRange(K, 'K1', 'K2');
                    Clear(xRec);
                end;
        end;
        Mode.Put('[I x=' + xRec.GetFilters() + '/' + xRec.CurrentKey() + '/' + xRec.K + ' r=' + Rec.GetFilters() + '/' + Rec.CurrentKey() + '/' + Rec.K + ']');
    end;

    trigger OnAfterInsert()
    var
        Mode: Codeunit "Z Mode";
        Act: Text;
    begin
        Mode.At('AI', Act);
        case Act of
            'CLR':
                Clear(xRec);
            'PROC':
                xRec.ClearMe();
            'TWICE':
                begin
                    Clear(xRec);
                    Rec.SetRange(K, 'K1', 'K2');
                    Clear(xRec);
                end;
        end;
        Mode.Put('[AI x=' + xRec.GetFilters() + '/' + xRec.CurrentKey() + '/' + xRec.K + ' r=' + Rec.GetFilters() + '/' + Rec.CurrentKey() + '/' + Rec.K + ']');
    end;

    trigger OnBeforeDelete()
    var
        Mode: Codeunit "Z Mode";
        Act: Text;
    begin
        Mode.At('BD', Act);
        case Act of
            'CLR':
                Clear(xRec);
            'PROC':
                xRec.ClearMe();
            'TWICE':
                begin
                    Clear(xRec);
                    Rec.SetRange(K, 'K1', 'K2');
                    Clear(xRec);
                end;
        end;
        Mode.Put('[BD x=' + xRec.GetFilters() + '/' + xRec.CurrentKey() + '/' + xRec.K + ' r=' + Rec.GetFilters() + '/' + Rec.CurrentKey() + '/' + Rec.K + ']');
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "Z Mode";
        Act: Text;
    begin
        Mode.At('D', Act);
        case Act of
            'CLR':
                Clear(xRec);
            'PROC':
                xRec.ClearMe();
            'TWICE':
                begin
                    Clear(xRec);
                    Rec.SetRange(K, 'K1', 'K2');
                    Clear(xRec);
                end;
        end;
        Mode.Put('[D x=' + xRec.GetFilters() + '/' + xRec.CurrentKey() + '/' + xRec.K + ' r=' + Rec.GetFilters() + '/' + Rec.CurrentKey() + '/' + Rec.K + ']');
    end;

    trigger OnAfterDelete()
    var
        Mode: Codeunit "Z Mode";
        Act: Text;
    begin
        Mode.At('AD', Act);
        case Act of
            'CLR':
                Clear(xRec);
            'PROC':
                xRec.ClearMe();
            'TWICE':
                begin
                    Clear(xRec);
                    Rec.SetRange(K, 'K1', 'K2');
                    Clear(xRec);
                end;
        end;
        Mode.Put('[AD x=' + xRec.GetFilters() + '/' + xRec.CurrentKey() + '/' + xRec.K + ' r=' + Rec.GetFilters() + '/' + Rec.CurrentKey() + '/' + Rec.K + ']');
    end;
}

codeunit 50132 "Z Mode"
{
    SingleInstance = true;

    var
        VSite: Text;
        VView: Text;
        VAct: Text;
        Log: Text;

    procedure Arm(NewSite: Text; NewView: Text; NewAct: Text)
    begin
        VSite := NewSite;
        VView := NewView;
        VAct := NewAct;
        Log := '';
    end;

    procedure At(Site: Text; var Act: Text)
    begin
        if Site = VSite then
            Act := VAct
        else
            Act := '';
    end;

    procedure Site(): Text
    begin
        exit(VSite);
    end;

    procedure View(): Text
    begin
        exit(VView);
    end;

    procedure Put(Line: Text)
    begin
        Log += Line;
    end;

    procedure All(): Text
    begin
        exit(Log);
    end;
}

codeunit 50133 "Z Worker"
{
    trigger OnRun()
    var
        R: Record "Z Row";
        Mode: Codeunit "Z Mode";
    begin
        if (Mode.View() = 'K') or (Mode.View() = 'FK') then
            R.SetCurrentKey(A);
        if (Mode.View() = 'F') or (Mode.View() = 'FK') then
            R.SetRange(K, 'K1', 'K3');
        if Mode.View() = 'G2' then begin
            R.FilterGroup(2);
            R.SetRange(K, 'K1', 'K3');
            R.FilterGroup(0);
        end;
        if (Mode.Site() = 'BD') or (Mode.Site() = 'D') or (Mode.Site() = 'AD') or (Mode.Site() = 'TD') then begin
            R.Get('K1');
            R.Delete(true);
        end else begin
            R.K := 'K9';
            R.Insert(true);
        end;
        Mode.Put(' after=' + R.GetFilters() + '/' + R.CurrentKey() + '/' + R.K + '/' + Format(R.Count()));
        R.FilterGroup(2);
        Mode.Put('/g2=' + R.GetFilters());
    end;
}
