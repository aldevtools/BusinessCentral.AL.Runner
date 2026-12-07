// The data item trees of al-runner issue 10378 and the shapes next to them, all Word layouts on Integer unless named. Probe: corpus pull
// request 1991, reports/layouts-word-render/WrSaveAsBranchNoRows.al (report ids of the probe in each comment).

table 97400 "NBT Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[20]) { } field(2; Data; Blob) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

// parent > (A, B), the parent breaks: the case of the issue (WrSaveAsBranchNoRows.al, report 91981)
report 97401 "NBT Branch"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtBranch.docx'; } }
    
}

// parent > (A, B), a row each (report 91980)
report 97402 "NBT Rows"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtRows.docx'; } }
    
}

// parent > (A, B), A and B break, the parent gives a row (91982)
report 97403 "NBT KidsBreak"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }  trigger OnPreDataItem() begin CurrReport.Break(); end; }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }  trigger OnPreDataItem() begin CurrReport.Break(); end; }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtKidsBreak.docx'; } }
    
}

// parent > (A > A1, B), the parent breaks (91985)
report 97404 "NBT NestParent"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } dataitem(A1; Integer) { DataItemTableView = where(Number = const(1)); column(A1Num; Number) { }   }  }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtNestParent.docx'; } }
    
}

// parent > A > (A1, A2), the parent breaks (91987)
report 97405 "NBT Deep"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } dataitem(A1; Integer) { DataItemTableView = where(Number = const(1)); column(A1Num; Number) { }   }dataitem(A2; Integer) { DataItemTableView = where(Number = const(1)); column(A2Num; Number) { }   }  } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtDeep.docx'; } }
    
}

// T1 > (A, B) and T2 > C, both top-level items break (91990)
report 97406 "NBT Tops"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtTops.docx'; } }
    
}

// only T1 breaks (91991)
report 97407 "NBT T1Only"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtT1Only.docx'; } }
    
}

// only T2 breaks (91992)
report 97408 "NBT T2Only"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   }  }dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtT2Only.docx'; } }
    
}

// parent > (A, B, C), the parent breaks (91994)
report 97409 "NBT Three"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   }dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtThree.docx'; } }
    
}

// four levels, the parent breaks: the depth is not a shape
report 97410 "NBT Four"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   }  }  } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtFour.docx'; } }
    
}

// a deeper tree that branches at two levels, the parent breaks
report 97411 "NBT FourBranch"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   }dataitem(D; Integer) { DataItemTableView = where(Number = const(1)); column(DNum; Number) { }   }  }dataitem(E; Integer) { DataItemTableView = where(Number = const(1)); column(ENum; Number) { }   }  }dataitem(F; Integer) { DataItemTableView = where(Number = const(1)); column(FNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtFourBranch.docx'; } }
    
}

// three top-level items with children, all break
report 97412 "NBT ThreeTops"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }dataitem(T3; Integer) { DataItemTableView = where(Number = const(1)); column(T3Num; Number) { } dataitem(D; Integer) { DataItemTableView = where(Number = const(1)); column(DNum; Number) { }   }dataitem(E; Integer) { DataItemTableView = where(Number = const(1)); column(ENum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtThreeTops.docx'; } }
    
}

// parent > (A, B), the parent breaks, an RDLC layout (91996)
report 97413 "NBT RdlcBranch"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/NbtRdlcBranch.rdl'; } }
    
}

// parent > A > (A1, A2), RDLC: the tree is not a shape
report 97414 "NBT RdlcDeep"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } dataitem(A1; Integer) { DataItemTableView = where(Number = const(1)); column(A1Num; Number) { }   }dataitem(A2; Integer) { DataItemTableView = where(Number = const(1)); column(A2Num; Number) { }   }  } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/NbtRdlcDeep.rdl'; } }
    
}

// parent > (A, B), the parent's view matches no row (WrSaveAsNestedNoRows.al:465 for one child)
report 97415 "NBT ViewEmpty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = filter('1&2')); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtViewEmpty.docx'; } }
    
}

// two top-level items with children, both views match no row
report 97416 "NBT TopsViewEmpty"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }  }dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtTopsViewEmpty.docx'; } }
    
}

// top-level items yielding no row in different ways: no cell
report 97417 "NBT Mixed"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { }   }  }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtMixed.docx'; } }
    
}

// an item below the parent has a trigger: no cell
report 97418 "NBT ChildTrigger"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }  trigger OnAfterGetRecord() begin Hits += 1; end; }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtChildTrigger.docx'; } }
    var Hits: Integer;
}

// an item below the parent has another view: no cell
report 97419 "NBT ChildOtherView"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(2)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtChildOtherView.docx'; } }
    
}

// the parent has another trigger too: no cell
report 97420 "NBT TopTrigger"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(P; Integer) { DataItemTableView = where(Number = const(1)); column(PNum; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { }   }dataitem(B; Integer) { DataItemTableView = where(Number = const(1)); column(BNum; Number) { }   } trigger OnPreDataItem() begin CurrReport.Break(); end; trigger OnAfterGetRecord() begin Hits += 1; end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtTopTrigger.docx'; } }
    var Hits: Integer;
}

// Corpus pull request 2013, WrSaveAsMixedTops.al: two top-level items in two different ways, each with one child (B break, V view empty, T empty table)
report 97460 "NBT ViewTable"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; "NBT Row") { column(T2Code; Code) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtViewTable.docx'; } }
}

report 97461 "NBT TableView"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; "NBT Row") { column(T1Code; Code) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtTableView.docx'; } }
}

report 97462 "NBT BreakTable"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; "NBT Row") { column(T2Code; Code) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtBreakTable.docx'; } }
}

report 97463 "NBT TableBreak"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; "NBT Row") { column(T1Code; Code) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtTableBreak.docx'; } }
}

report 97464 "NBT ViewBreak"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; Integer) { DataItemTableView = where(Number = const(1)); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtViewBreak.docx'; } }
}

report 97465 "NBT TableTable"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; "NBT Row") { column(T1Code; Code) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } } dataitem(T2; "NBT Row") { column(T2Code; Code) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtTableTable.docx'; } }
}

report 97466 "NBT MixedThree"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } } dataitem(T3; "NBT Row") { column(T3Code; Code) { } dataitem(D; Integer) { DataItemTableView = where(Number = const(1)); column(DNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtMixedThree.docx'; } }
}

report 97467 "NBT MixedRdlc"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/NbtMixedRdlc.rdl'; } }
}


// Four top-level items and none below them, the ways B, V, T, B (WrSaveAsMixedTops.al:1932 four tops, :2220 the leaf)
report 97468 "NBT FourLeaf"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } } dataitem(T3; "NBT Row") { column(T3Code; Code) { } } dataitem(T4; Integer) { DataItemTableView = where(Number = const(1)); column(T4Num; Number) { } trigger OnPreDataItem() begin CurrReport.Break(); end; }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtFourLeaf.docx'; } }
}

// Break, empty view, empty table with an RDLC layout (WrSaveAsMixedTops.al:2934, report 92547)
report 97469 "NBT MixedThreeRdlc"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } } dataitem(T3; "NBT Row") { column(T3Code; Code) { } dataitem(D; Integer) { DataItemTableView = where(Number = const(1)); column(DNum; Number) { } } }
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/NbtMixedThreeRdlc.rdl'; } }
}

// The third top-level item gives a row (WrSaveAsMixedTops.al:2124 RBV, :2188 BVR)
report 97470 "NBT MixedRow"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(T1; Integer) { DataItemTableView = where(Number = const(1)); column(T1Num; Number) { } dataitem(A; Integer) { DataItemTableView = where(Number = const(1)); column(ANum; Number) { } } trigger OnPreDataItem() begin CurrReport.Break(); end; } dataitem(T2; Integer) { DataItemTableView = where(Number = filter('1&2')); column(T2Num; Number) { } dataitem(C; Integer) { DataItemTableView = where(Number = const(1)); column(CNum; Number) { } } } dataitem(T3; Integer) { DataItemTableView = where(Number = const(1)); column(T3Num; Number) { } dataitem(D; Integer) { DataItemTableView = where(Number = const(1)); column(DNum; Number) { } } }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NbtMixedRow.docx'; } }
}
