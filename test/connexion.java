package test;
import javax.swing.BorderFactory;
import javax.swing.JButton;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JPanel;
import javax.swing.JPasswordField;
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

public class connexion extends JFrame {

    private final JTextField login_field = new JTextField(22);
    private final JPasswordField mot_de_passe_field = new JPasswordField(22);
    private final JLabel message_label = new JLabel(" ");

    private final JButton se_connecter_button = new JButton("Se connecter");
    private final JButton quitter_button = new JButton("Quitter");

    public connexion() {
        super("Connexion");
        setDefaultCloseOperation(WindowConstants.EXIT_ON_CLOSE);

        JPanel root = new JPanel(new BorderLayout(10, 10));
        root.setBorder(BorderFactory.createEmptyBorder(15, 15, 15, 15));

        root.add(build_login_panel(), BorderLayout.CENTER);
        root.add(build_actions_panel(), BorderLayout.SOUTH);

        setContentPane( root );
        pack();
        setMinimumSize(new Dimension(420, 220));
        setLocationRelativeTo(null);
    }

    private JPanel build_login_panel() {
        JPanel panel = new JPanel(new GridBagLayout());
        panel.setBorder(BorderFactory.createTitledBorder("Authentification"));

        GridBagConstraints gbc = new GridBagConstraints();
        gbc.insets = new Insets(6, 6, 6, 6);
        gbc.anchor = GridBagConstraints.WEST;

        int row = 0;
        add_field_row(panel, gbc, row++, "Identifiant (login) :", login_field);
        add_field_row(panel, gbc, row++, "Mot de passe :", mot_de_passe_field);

        gbc.gridx = 0;
        gbc.gridy = row;
        gbc.gridwidth = 2;
        gbc.fill = GridBagConstraints.HORIZONTAL;
        gbc.weightx = 1.0;
        panel.add(message_label, gbc);

        return panel;
    }

    private JPanel build_actions_panel() {
        JPanel panel = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 4));
        panel.add(quitter_button);
        panel.add(se_connecter_button);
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
        gbc.gridwidth = 1;
        gbc.fill = GridBagConstraints.NONE;
        gbc.weightx = 0;
        panel.add(new JLabel(label_text), gbc);

        gbc.gridx = 1;
        gbc.gridy = row;
        gbc.gridwidth = 1;
        gbc.fill = GridBagConstraints.HORIZONTAL;
        gbc.weightx = 1.0;
        panel.add(component, gbc);
    }


    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> new connexion().setVisible(true));
    }
}
