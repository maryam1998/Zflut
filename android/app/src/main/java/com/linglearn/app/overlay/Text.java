package com.linglearn.app.overlay;

import android.graphics.Rect;

import java.util.ArrayList;
import java.util.List;

/** نتیجه‌ی مشترکِ OCR (ML Kit و PaddleOCR) با همان نام‌های متدِ ML Kit تا منطقِ ذره‌بین تغییر نکند. */
final class Text {
    private final List<TextBlock> blocks = new ArrayList<>();

    List<TextBlock> getTextBlocks() { return blocks; }

    static final class Element {
        private final Rect box; private final String text;
        Element(Rect box, String text) { this.box = box; this.text = text; }
        Rect getBoundingBox() { return box; }
        String getText() { return text; }
    }

    static final class Line {
        private final Rect box; private final String text; private final List<Element> elements;
        Line(Rect box, String text, List<Element> elements) { this.box = box; this.text = text; this.elements = elements; }
        Rect getBoundingBox() { return box; }
        String getText() { return text; }
        List<Element> getElements() { return elements; }
    }

    static final class TextBlock {
        private final Rect box; private final String text, language; private final List<Line> lines;
        TextBlock(Rect box, String text, String language, List<Line> lines) {
            this.box = box; this.text = text; this.language = language; this.lines = lines;
        }
        Rect getBoundingBox() { return box; }
        String getText() { return text; }
        String getRecognizedLanguage() { return language; }
        List<Line> getLines() { return lines; }
    }

    static Text from(com.google.mlkit.vision.text.Text src) {
        Text out = new Text();
        for (com.google.mlkit.vision.text.Text.TextBlock b : src.getTextBlocks()) {
            List<Line> lines = new ArrayList<>();
            for (com.google.mlkit.vision.text.Text.Line l : b.getLines()) {
                List<Element> els = new ArrayList<>();
                for (com.google.mlkit.vision.text.Text.Element e : l.getElements()) els.add(new Element(e.getBoundingBox(), e.getText()));
                lines.add(new Line(l.getBoundingBox(), l.getText(), els));
            }
            out.blocks.add(new TextBlock(b.getBoundingBox(), b.getText(), b.getRecognizedLanguage(), lines));
        }
        return out;
    }
}
