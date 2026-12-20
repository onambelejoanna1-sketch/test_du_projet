package test;

import javax.swing.BorderFactory;
import javax.swing.JButton;
import javax.swing.JComboBox;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JPanel;
import javax.swing.JTextField;
import javax.swing.SwingUtilities;
import javax.swing.WindowConstants;
import java.awt.BorderLayout;
import java.awt.Component;
import java.awt.Dimension;
import java.awt.FlowLayout;
import java.awt.GridBagConstraints;
import java.awt.GridBagLayout;
import java.awt.Insets;

public class article_edition extends JFrame {

    private final JTextField ref_article_field = new JTextField(16);
    private final JTextField designation_field = new JTextField(28);
    private final JComboBox<String> nature_article_combo =
            new JComboBox<>(new String[]{"FOURNITURE / MATÉRIEL", "MAIN-D'ŒUVRE / SERVICE"});
    private final JComboBox<String> famille_combo =
            new JComboBox<>(new String[]{"ÉLECTRICITÉ", "PLOMBERIE", "MAÇONNERIE", "MAINTENANCE"});
    private final JComboBox<String> unite_combo =
            new JComboBox<>(new String[]{"M — Metre", "H — Heure", "J — Jour", "M — Mètre", "FORF — Forfait"});
    private final JTextField prix_catalogue_ht_field = new JTextField(16);

    private final JButton enregistrer_button = new JButton("Enregistrer");
    private final JButton annuler_button = new JButton("Annuler");

    public article_edition() {
        super("Fiche Article — Création / Édition");
        setDefaultCloseOperation(WindowConstants.EXIT_ON_CLOSE);

        JPanel root = new JPanel(new BorderLayout(10, 10));
        root.setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        root.add(build_article_info_panel(), BorderLayout.CENTER);
        root.add(build_actions_panel(), BorderLayout.SOUTH);

        populate_sample_preview();

        setContentPane(root);
        pack();
        setMinimumSize(new Dimension(560, 320));
        setLocationRelativeTo(null);
    }

    private JPanel build_article_info_panel() {
        JPanel panel = new JPanel(new GridBagLayout());
        panel.setBorder(BorderFactory.createTitledBorder("Informations article"));

        GridBagConstraints gbc = new GridBagConstraints();
        gbc.insets = new Insets(5, 6, 5, 6);
        gbc.anchor = GridBagConstraints.WEST;

        int row = 0;
        add_field_row(panel, gbc, row++, "Réf article :", ref_article_field);
        add_field_row(panel, gbc, row++, "Désignation :", designation_field);
        add_field_row(panel, gbc, row++, "Nature article :", nature_article_combo);
        add_field_row(panel, gbc, row++, "Famille :", famille_combo);
        add_field_row(panel, gbc, row++, "Unité :", unite_combo);
        add_field_row(panel, gbc, row++, "Prix catalogue HT (FCFA) :", prix_catalogue_ht_field);

        return panel;
    }

    private JPanel build_actions_panel() {
        JPanel panel = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 4));
        panel.add(annuler_button);
        panel.add(enregistrer_button);
        return panel;
    }

    private void add_field_row(
            JPanel panel,
            GridBagConstraints gbc,
            int row,
            String label_text,
            Component component
    ) {
        gbc.gridx = 0;
        gbc.gridy = row;
        gbc.fill = GridBagConstraints.NONE;
        gbc.weightx = 0;
        panel.add(new JLabel(label_text), gbc);

        gbc.gridx = 1;
        gbc.gridy = row;
        gbc.fill = GridBagConstraints.HORIZONTAL;
        gbc.weightx = 1.0;
        panel.add(component, gbc);
    }

    private void populate_sample_preview() {
        ref_article_field.setText("0042");
        designation_field.setText( "Tchoukeur" );
        nature_article_combo.setSelectedItem("FOURNITURE / MATÉRIEL");
        famille_combo.setSelectedItem("ÉLECTRICITÉ");
        unite_combo.setSelectedItem("U — Unité");
        prix_catalogue_ht_field.setText("28500");
    }

    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> new article_edition().setVisible(true));
    }
}
