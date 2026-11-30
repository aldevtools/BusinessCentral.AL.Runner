// Neighbor shapes of al-runner issue 9772: table extensions of one app on one table, name order against id order.
table 50780 "NB Pair Agree"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; F; Text[250]) { trigger OnValidate() begin Log += 'own;'; end; }
        field(3; P; Text[250]) { }
        field(4; Log; Text[250]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}
tableextension 50781 "NB PA A" extends "NB Pair Agree"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50781b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50781a;'; end;
        }
        modify(P)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50781b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50781a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50781insert;'; end;
    trigger OnModify() begin Rec.Log += '50781modify;'; end;
    trigger OnDelete() begin Rec.Log += '50781delete;'; end;
}
tableextension 50782 "NB PA B" extends "NB Pair Agree"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50782b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50782a;'; end;
        }
        modify(P)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50782b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50782a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50782insert;'; end;
    trigger OnModify() begin Rec.Log += '50782modify;'; end;
    trigger OnDelete() begin Rec.Log += '50782delete;'; end;
}
table 50783 "NB Pair Swap"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; F; Text[250]) { trigger OnValidate() begin Log += 'own;'; end; }
        field(3; P; Text[250]) { }
        field(4; Log; Text[250]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}
tableextension 50784 "NB PS Z" extends "NB Pair Swap"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50784b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50784a;'; end;
        }
        modify(P)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50784b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50784a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50784insert;'; end;
    trigger OnBeforeInsert() begin Rec.Log += '50784beforeinsert;'; end;
    trigger OnAfterInsert() begin Rec.Log += '50784afterinsert;'; end;
    trigger OnModify() begin Rec.Log += '50784modify;'; end;
    trigger OnDelete() begin Rec.Log += '50784delete;'; end;
    trigger OnRename() begin Rec.Log += '50784rename;'; end;
}
tableextension 50785 "NB PS A" extends "NB Pair Swap"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50785b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50785a;'; end;
        }
        modify(P)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50785b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50785a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50785insert;'; end;
    trigger OnBeforeInsert() begin Rec.Log += '50785beforeinsert;'; end;
    trigger OnAfterInsert() begin Rec.Log += '50785afterinsert;'; end;
    trigger OnModify() begin Rec.Log += '50785modify;'; end;
    trigger OnDelete() begin Rec.Log += '50785delete;'; end;
    trigger OnRename() begin Rec.Log += '50785rename;'; end;
}
table 50786 "NB Three"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; F; Text[250]) { trigger OnValidate() begin Log += 'own;'; end; }
        field(3; P; Text[250]) { }
        field(4; Log; Text[250]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}
tableextension 50787 "NB T3 B" extends "NB Three"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50787b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50787a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50787insert;'; end;
}
tableextension 50788 "NB T3 C" extends "NB Three"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50788b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50788a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50788insert;'; end;
}
tableextension 50789 "NB T3 A" extends "NB Three"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50789b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50789a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50789insert;'; end;
}
table 50790 "NB Four"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; F; Text[250]) { trigger OnValidate() begin Log += 'own;'; end; }
        field(3; P; Text[250]) { }
        field(4; Log; Text[250]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}
tableextension 50791 "NB F4 D" extends "NB Four"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50791b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50791a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50791insert;'; end;
}
tableextension 50792 "NB F4 C" extends "NB Four"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50792b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50792a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50792insert;'; end;
}
tableextension 50793 "NB F4 B" extends "NB Four"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50793b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50793a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50793insert;'; end;
}
tableextension 50794 "NB F4 A" extends "NB Four"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50794b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50794a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50794insert;'; end;
}
tableextension 50795 "NB X Z" extends "NB X"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50795b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50795a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50795insert;'; end;
}
tableextension 50796 "NB X A" extends "NB X"
{
    fields
    {
        modify(F)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50796b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50796a;'; end;
        }
    }
    trigger OnInsert() begin Rec.Log += '50796insert;'; end;
}
tableextension 50797 "NB XF Z" extends "NB X"
{
    fields
    {
        modify(Added)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50797b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50797a;'; end;
        }
    }
}
tableextension 50798 "NB XF A" extends "NB X"
{
    fields
    {
        modify(Added)
        {
            trigger OnBeforeValidate() begin Rec.Log += '50798b;'; end;
            trigger OnAfterValidate() begin Rec.Log += '50798a;'; end;
        }
    }
}

page 50799 "NB Pair Swap Card"
{
    PageType = Card;
    SourceTable = "NB Pair Swap";
    ApplicationArea = All;
    layout { area(Content) { field(K; Rec.K) { ApplicationArea = All; } field(F; Rec.F) { ApplicationArea = All; } field(Log; Rec.Log) { ApplicationArea = All; } } }
}
