package com.lazaer.ds3;

import java.util.Collections;

/** bb-android 0540 (public issue #18): PadBridge.button against Android's own key layouts (AOSP data/keyboards, the button
 *  lines as "scancode=label"). Run by tests/pad/run.sh. "pos": what the bottom, right, left and top buttons must give. */
public final class PadLayoutTest {
    private static int failed, checked;
    private static int code(String label) {
        String[] n={"A","B","C","X","Y","Z","L1","R1","L2","R2","THUMBL","THUMBR","START","SELECT","MODE"}; // KEYCODE_BUTTON_A = 96 ...
        for (int i=0;i<n.length;++i) if (n[i].equals(label)) return 96+i;
        return label.equals("1") ? 188 : 0;
    }
    private static void is(String what,String want,String got) {
        ++checked;
        if (want==null ? got!=null : !want.equals(got)) { ++failed; System.out.println("FAIL "+what+": want "+want+", got "+got); }
    }
    /** wants: "scancode=name" for each button, checked in the order given. */
    private static void pad(String name,String layout,String wants) {
        for (String w:wants.split(" ")) {
            String[] kv=w.split("="); int scan=Integer.parseInt(kv[0]), key=0;
            for (String l:layout.split(" ")) if (l.startsWith(kv[0]+"=")) key=code(l.substring(l.indexOf('=')+1));
            is(name+" "+scan,kv[1].equals("null") ? null : kv[1],PadBridge.button(scan,key,name));
        }
    }
    public static void main(String[] args) {
        String all="304=cross 305=circle 307=square 308=triangle 310=l1 311=r1 312=l2 313=r2 314=touchpad 315=options 317=l3 318=r3";
        String generic="304=A 305=B 306=C 307=X 308=Y 309=Z 310=L1 311=R1 312=L2 313=R2 314=SELECT 315=START 316=MODE 317=THUMBL 318=THUMBR";
        pad("generic (the Thor's pad)",generic,all);
        pad("no key layout","",all); // KEYCODE_UNKNOWN: the scancodes
        pad("Xbox Bluetooth 045e:02e0","304=A 305=B 306=X 307=Y 308=L1 309=R1 310=SELECT 311=START 312=THUMBL 313=THUMBR",
            "304=cross 305=circle 306=square 307=triangle 308=l1 309=r1 310=touchpad 311=options 312=l3 313=r3");
        String sony="304=A 305=B 307=Y 308=X 310=L1 311=R1 312=L2 313=R2 314=SELECT 315=START 316=MODE 317=THUMBL 318=THUMBR";
        String north="304=cross 305=circle 307=triangle 308=square 310=l1 311=r1 312=l2 313=r2 314=touchpad 315=options 317=l3 318=r3";
        pad("DualSense 054c:0ce6",sony,north);
        pad("Switch Pro 057e:2009","304=A 305=B 307=Y 308=X 310=L1 311=R1 312=L2 313=R2 314=SELECT 315=START 309=MODE 317=THUMBL 318=THUMBR",north);
        pad("DualShock 4 054c:09cc","304=X 305=A 306=B 307=Y 308=L1 309=R1 310=L2 311=R2 312=SELECT 313=START 314=THUMBL 315=THUMBR 317=1",
            "305=cross 306=circle 304=square 307=triangle 308=l1 309=r1 310=l2 311=r2 312=touchpad 313=options 314=l3 315=r3 317=null");
        // Labels by print: the positions must stay as they were before 0540 (the scancodes').
        pad("8BitDo 2dc8:6101","304=B 305=A 306=MODE 307=Y 308=X 310=L1 311=R1 312=L2 313=R2 314=SELECT 315=START 317=THUMBL 318=THUMBR",all);
        is("only the 8BitDo is kept as labelled","[8BitDo 2dc8:6101]",PadBridge.labelledPads().toString());
        PadBridge.labelledPads(Collections.singleton("saved"));
        is("a saved labelled pad, before its bottom button is pressed","square",PadBridge.button(307,code("Y"),"saved"));
        is("a key event without a scancode (adb input)","cross",PadBridge.button(0,code("A"),""));
        is("a phone key","null",String.valueOf(PadBridge.button(114,25,"")));
        System.out.println("PadLayoutTest: "+(failed==0 ? "ok" : failed+" FAILED")+" ("+checked+" checks)");
        if (failed!=0) System.exit(1);
    }
}
