use serde::{Deserialize, Serialize};
use std::collections::HashMap;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TreeNodeInput {
    pub id: String,
    pub parent_id: Option<String>,
    pub kind: String,
    pub label: String,
    pub color_hex: String,
    #[serde(default)]
    pub width: f32,
    #[serde(default)]
    pub height: f32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LayoutNode {
    pub id: String,
    pub parent_id: Option<String>,
    pub kind: String,
    pub label: String,
    pub color_hex: String,
    pub x: f32,
    pub y: f32,
    pub width: f32,
    pub height: f32,
    pub depth: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LayoutEdge {
    pub from_id: String,
    pub to_id: String,
    pub x1: f32,
    pub y1: f32,
    pub cx1: f32,
    pub cy1: f32,
    pub cx2: f32,
    pub cy2: f32,
    pub x2: f32,
    pub y2: f32,
    pub color_hex: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TreeLayoutResult {
    pub nodes: Vec<LayoutNode>,
    pub edges: Vec<LayoutEdge>,
    pub total_width: f32,
    pub total_height: f32,
}

/// Deterministic Left-to-Right Reingold-Tilford-inspired layout engine.
/// Produces collision-free coordinates and cubic Bezier edge control points.
pub fn compute_lr_layout(inputs: &[TreeNodeInput]) -> TreeLayoutResult {
    if inputs.is_empty() {
        return TreeLayoutResult {
            nodes: vec![],
            edges: vec![],
            total_width: 0.0,
            total_height: 0.0,
        };
    }

    let mut by_id: HashMap<&str, &TreeNodeInput> = HashMap::new();
    let mut children: HashMap<&str, Vec<&str>> = HashMap::new();
    let mut roots: Vec<&str> = Vec::new();

    for n in inputs {
        by_id.insert(n.id.as_str(), n);
    }
    for n in inputs {
        if let Some(ref pid) = n.parent_id {
            if by_id.contains_key(pid.as_str()) && pid != &n.id {
                children.entry(pid.as_str()).or_default().push(n.id.as_str());
                continue;
            }
        }
        roots.push(n.id.as_str());
    }

    let col_gap = 64.0_f32;
    let row_gap = 18.0_f32;
    let margin = 24.0_f32;

    fn default_size(n: &TreeNodeInput) -> (f32, f32) {
        let w = if n.width > 10.0 {
            n.width
        } else {
            match n.kind.as_str() {
                "root" => 152.0,
                "category" => 182.0,
                "trigger" => 190.0,
                _ => 228.0,
            }
        };
        let h = if n.height > 10.0 {
            n.height
        } else {
            let lines = ((n.label.chars().count() as f32) / 22.0).ceil().clamp(1.0, 3.0);
            match n.kind.as_str() {
                "root" => 58.0,
                "category" => 52.0,
                _ => 42.0 + (lines - 1.0) * 16.0,
            }
        };
        (w, h)
    }

    fn measure<'a>(
        id: &'a str,
        by_id: &HashMap<&'a str, &'a TreeNodeInput>,
        children: &HashMap<&'a str, Vec<&'a str>>,
        memo: &mut HashMap<&'a str, f32>,
        row_gap: f32,
        visiting: &mut HashMap<&'a str, bool>,
    ) -> f32 {
        if let Some(h) = memo.get(id) {
            return *h;
        }
        if *visiting.get(id).unwrap_or(&false) {
            return 54.0;
        }
        visiting.insert(id, true);
        let (_, own_h) = default_size(by_id[id]);
        let child_sum = if let Some(list) = children.get(id) {
            if list.is_empty() {
                0.0
            } else {
                let mut sum = 0.0;
                for (i, cid) in list.iter().enumerate() {
                    if i > 0 {
                        sum += row_gap;
                    }
                    sum += measure(cid, by_id, children, memo, row_gap, visiting);
                }
                sum
            }
        } else {
            0.0
        };
        visiting.insert(id, false);
        let total = own_h.max(child_sum);
        memo.insert(id, total);
        total
    }

    let mut subtree_h: HashMap<&str, f32> = HashMap::new();
    let mut visiting: HashMap<&str, bool> = HashMap::new();
    for r in &roots {
        measure(r, &by_id, &children, &mut subtree_h, row_gap, &mut visiting);
    }

    let mut layout_nodes: Vec<LayoutNode> = Vec::with_capacity(inputs.len());
    let mut node_pos: HashMap<&str, (f32, f32, f32, f32, String)> = HashMap::new();
    let mut max_x = 0.0_f32;
    let mut max_y = 0.0_f32;

    fn place<'a>(
        id: &'a str,
        x: f32,
        y_top: f32,
        depth: usize,
        by_id: &HashMap<&'a str, &'a TreeNodeInput>,
        children: &HashMap<&'a str, Vec<&'a str>>,
        subtree_h: &HashMap<&'a str, f32>,
        col_gap: f32,
        row_gap: f32,
        out: &mut Vec<LayoutNode>,
        node_pos: &mut HashMap<&'a str, (f32, f32, f32, f32, String)>,
        max_x: &mut f32,
        max_y: &mut f32,
    ) {
        let n = by_id[id];
        let (w, h) = default_size(n);
        let span = *subtree_h.get(id).unwrap_or(&h);
        let y = y_top + (span - h) * 0.5;

        *max_x = max_x.max(x + w);
        *max_y = max_y.max(y + h);

        out.push(LayoutNode {
            id: n.id.clone(),
            parent_id: n.parent_id.clone(),
            kind: n.kind.clone(),
            label: n.label.clone(),
            color_hex: n.color_hex.clone(),
            x,
            y,
            width: w,
            height: h,
            depth,
        });
        node_pos.insert(id, (x, y, w, h, n.color_hex.clone()));

        if let Some(list) = children.get(id) {
            let mut total_children_h = 0.0_f32;
            for (i, cid) in list.iter().enumerate() {
                if i > 0 {
                    total_children_h += row_gap;
                }
                total_children_h += *subtree_h.get(cid).unwrap_or(&54.0);
            }
            let mut cursor_y = y_top + (span - total_children_h).max(0.0) * 0.5;
            for cid in list {
                let c_span = *subtree_h.get(cid).unwrap_or(&54.0);
                place(
                    cid,
                    x + w + col_gap,
                    cursor_y,
                    depth + 1,
                    by_id,
                    children,
                    subtree_h,
                    col_gap,
                    row_gap,
                    out,
                    node_pos,
                    max_x,
                    max_y,
                );
                cursor_y += c_span + row_gap;
            }
        }
    }

    let mut root_y = margin;
    for r in &roots {
        let span = *subtree_h.get(r).unwrap_or(&60.0);
        place(
            r,
            margin,
            root_y,
            0,
            &by_id,
            &children,
            &subtree_h,
            col_gap,
            row_gap,
            &mut layout_nodes,
            &mut node_pos,
            &mut max_x,
            &mut max_y,
        );
        root_y += span + row_gap * 1.5;
    }

    let mut edges: Vec<LayoutEdge> = Vec::new();
    for n in &layout_nodes {
        if let Some(ref pid) = n.parent_id {
            if let Some((px, py, pw, ph, _)) = node_pos.get(pid.as_str()) {
                let x1 = px + pw;
                let y1 = py + ph * 0.5;
                let x2 = n.x;
                let y2 = n.y + n.height * 0.5;
                let dx = (x2 - x1).max(24.0) * 0.5;
                edges.push(LayoutEdge {
                    from_id: pid.clone(),
                    to_id: n.id.clone(),
                    x1,
                    y1,
                    cx1: x1 + dx,
                    cy1: y1,
                    cx2: x2 - dx,
                    cy2: y2,
                    x2,
                    y2,
                    color_hex: n.color_hex.clone(),
                });
            }
        }
    }

    TreeLayoutResult {
        nodes: layout_nodes,
        edges,
        total_width: max_x + margin,
        total_height: max_y + margin,
    }
}
