report 59170 "NB Two Layouts"
{
    DefaultRenderingLayout = FirstLayout;
    dataset
    {
        dataitem(Int; Integer)
        {
            column(Number; Number) { }
        }
    }
    rendering
    {
        layout(FirstLayout) { Type = RDLC; LayoutFile = './src/First.rdlc'; }
        layout(SecondLayout) { Type = RDLC; LayoutFile = './src/Second.rdlc'; }
        layout(WordLayoutNb) { Type = Word; LayoutFile = './src/Word.docx'; }
    }
}

report 59171 "NB Broken Default"
{
    DefaultRenderingLayout = BrokenLayout;
    dataset
    {
        dataitem(Int; Integer)
        {
            column(Number; Number) { }
        }
    }
    rendering
    {
        layout(BrokenLayout) { Type = RDLC; LayoutFile = './src/Broken.rdlc'; }
        layout(WorkingLayout) { Type = RDLC; LayoutFile = './src/Working.rdlc'; }
    }
}

report 59172 "NB With PreReport"
{
    DefaultRenderingLayout = FirstLayout;
    dataset
    {
        dataitem(Int; Integer)
        {
            column(Number; Number) { }
        }
    }
    rendering
    {
        layout(FirstLayout) { Type = RDLC; LayoutFile = './src/First.rdlc'; }
    }
    trigger OnPreReport()
    begin
    end;
}

report 59173 "NB Extended"
{
    DefaultRenderingLayout = FirstLayout;
    dataset
    {
        dataitem(Int; Integer)
        {
            column(Number; Number) { }
        }
    }
    rendering
    {
        layout(FirstLayout) { Type = RDLC; LayoutFile = './src/First.rdlc'; }
    }
}

reportextension 59174 "NB Extended Ext" extends "NB Extended"
{
    rendering
    {
        layout(ExtLayout) { Type = RDLC; LayoutFile = './src/Ext.rdlc'; }
    }
}

report 59177 "NB Column Call"
{
    DefaultRenderingLayout = FirstLayout;
    dataset
    {
        dataitem(Int; Integer)
        {
            column(Doubled; Double(Number)) { }
        }
    }
    rendering
    {
        layout(FirstLayout) { Type = RDLC; LayoutFile = './src/First.rdlc'; }
    }
    local procedure Double(Value: Integer): Integer
    begin
        exit(Value * 2);
    end;
}

codeunit 59178 "NB Layout Code Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SelectReportLayoutCode', '', false, false)]
    local procedure LayoutCode()
    begin
    end;
}

codeunit 59179 "NB Binder"
{
    SingleInstance = true;

    var
        Sub: Codeunit "NB Layout Code Sub";

    procedure Bind()
    begin
        BindSubscription(Sub);
    end;
}

codeunit 59175 "NB Layout Events"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SelectedBuiltinLayoutType', '', false, false)]
    local procedure BuiltinType(ObjectID: Integer; var LayoutType: Option "None",RDLC,Word,Excel,Custom)
    begin
    end;
}
