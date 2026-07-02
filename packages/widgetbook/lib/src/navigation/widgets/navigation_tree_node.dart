import 'package:flutter/material.dart';
import 'package:meta/meta.dart';

import '../../state/widgetbook_state.dart';
import '../nodes/nodes.dart';
import 'navigation_tree_tile.dart';

@internal
class NavigationTreeNode extends StatefulWidget {
  const NavigationTreeNode({
    super.key,
    required this.node,
    this.selectedNode,
    this.onNodeSelected,
    this.enableLeafComponents = true,
    this.depth = 0,
    this.cascadeExpanded = false,
  });

  final WidgetbookNode node;
  final WidgetbookNode? selectedNode;
  final ValueChanged<WidgetbookNode>? onNodeSelected;
  final bool enableLeafComponents;

  /// Depth in the navigation tree; top-level nodes are 0. Only depth-0 nodes
  /// start expanded, so the tree opens collapsed below the root folder.
  final int depth;

  /// Set by an ancestor that was expanded by the user, so the whole subtree
  /// opens at once instead of one level per tap.
  final bool cascadeExpanded;

  @override
  State<NavigationTreeNode> createState() => _NavigationTreeNodeState();
}

class _NavigationTreeNodeState extends State<NavigationTreeNode> {
  late bool isExpanded = widget.depth == 0 || widget.cascadeExpanded;
  bool _seeded = false;

  // True once the user expanded this node, so its children cascade open.
  bool _userExpanded = false;

  bool get _cascadeDown => _userExpanded || widget.cascadeExpanded;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Seed once per mount. Top-level nodes open; deeper nodes stay collapsed,
    // unless a search query is active or an ancestor cascaded the subtree open.
    if (!_seeded) {
      final query = WidgetbookState.of(context).query ?? '';
      isExpanded = widget.depth == 0 || widget.cascadeExpanded || query.isNotEmpty;
      _seeded = true;
    }
  }

  @override
  void didUpdateWidget(NavigationTreeNode oldWidget) {
    super.didUpdateWidget(oldWidget);

    // A cascade reaching an already-mounted node opens it too.
    if (widget.cascadeExpanded && !oldWidget.cascadeExpanded) {
      isExpanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    const animationDuration = Duration(
      milliseconds: 200,
    );

    final isLeafComponent =
        widget.enableLeafComponents &&
        widget.node is WidgetbookComponent &&
        widget.node.children?.length == 1;

    // Redirect interactions to the use-case of the leaf component,
    // so that when it's clicked, the route is updated to the use-case
    // of the leaf component, and not the leaf component itself.
    final targetNode = isLeafComponent
        ? widget.node.children!.first
        : widget.node;

    return Column(
      children: [
        NavigationTreeTile(
          node: widget.node,
          isExpanded: isExpanded,
          isSelected: targetNode.path == widget.selectedNode?.path,
          enableLeafComponents: widget.enableLeafComponents,
          onTap: () {
            setState(() {
              isExpanded = !isExpanded;
              // Cascade the subtree open only when the user opens the node.
              _userExpanded = isExpanded;
            });
            widget.onNodeSelected?.call(targetNode);
          },
        ),
        if (widget.node.children != null && !isLeafComponent)
          ClipRect(
            child: AnimatedSlide(
              duration: animationDuration,
              curve: Curves.easeInOut,
              offset: Offset(0, isExpanded ? 0 : -1),
              child: AnimatedAlign(
                duration: animationDuration,
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                heightFactor: isExpanded ? 1 : 0,
                child: ListView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: widget.node.children!.length,
                  shrinkWrap: true,
                  itemBuilder: (context, index) => NavigationTreeNode(
                    node: widget.node.children![index],
                    selectedNode: widget.selectedNode,
                    onNodeSelected: widget.onNodeSelected,
                    enableLeafComponents: widget.enableLeafComponents,
                    depth: widget.depth + 1,
                    cascadeExpanded: _cascadeDown,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
