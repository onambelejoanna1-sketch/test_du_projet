package structure;

import java.awt.LayoutManager;
import java.awt.event.KeyAdapter;
import java.awt.event.KeyEvent;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.text.DecimalFormat;
import java.text.DecimalFormatSymbols;
import java.text.NumberFormat;
import java.util.Locale;

import javax.swing.JComponent;
import javax.swing.JFormattedTextField;
import javax.swing.JLabel;
import javax.swing.JTextField;
import javax.swing.SwingConstants;
import javax.swing.text.NumberFormatter;
import java.awt.Component;
import java.awt.Container;
import java.awt.Dimension;

//La classe represente le modele et la vue d'une ligne d'un document

public class Ligne extends JComponent{

    JLabel numero;

    JTextField libelle;
    JFormattedTextField quantite;

    JFormattedTextField nombre_de_jours;
    JFormattedTextField nombre_de_personnes;

    JFormattedTextField prix_unitaire_hors_taxe;
    JLabel montant_hors_taxe;

    Section section;

    boolean ligne_reguliere = true;

    private static final DecimalFormat FORMAT_FCFA = creer_format_fcfa();

    public Ligne() {

        this( true );
    }

    public Ligne( boolean ligne_reguliere ){

        this.ligne_reguliere = ligne_reguliere;

        this.numero = new JLabel();

        this.numero.setHorizontalAlignment(SwingConstants.RIGHT);
        this.numero.addPropertyChangeListener( "numero", ( e ) -> {

            Integer nouvelle_valeur = (Integer)e.getNewValue();
            this.numero.setText( Integer.toString( nouvelle_valeur ) );

        });
        this.numero.putClientProperty( "numero", 0 );
        this.add( this.numero );

        this.libelle = new JTextField();
        this.add( this.libelle );

        this.prix_unitaire_hors_taxe = creer_champ_numerique( false );
        this.add( this.prix_unitaire_hors_taxe );

        this.montant_hors_taxe = new JLabel( formater_fcfa( BigDecimal.ZERO ) );
        this.montant_hors_taxe.setHorizontalAlignment( SwingConstants.RIGHT );
        this.add( this.montant_hors_taxe );

        if (this.ligne_reguliere) {

            this.quantite = creer_champ_numerique( true );
            this.add( this.quantite );

            lier_recalcul( this.quantite, this.prix_unitaire_hors_taxe );

        } else {

            this.nombre_de_jours = creer_champ_numerique( true );
            this.nombre_de_personnes = creer_champ_numerique( true );
            this.add( this.nombre_de_personnes );
            this.add( this.nombre_de_jours );

            lier_recalcul( this.nombre_de_jours, this.nombre_de_personnes, this.prix_unitaire_hors_taxe );
        }

        this.setLayout( new AgenceurLigne() );

        this.putClientProperty( "montant_hors_taxe", 0 );

    }

    public void recalculer_montant_hors_taxe() {

        BigDecimal total;
        if( this.ligne_reguliere ) {

            BigDecimal qte = lire_valeur_champ(this.quantite);
            BigDecimal pu = lire_valeur_champ(this.prix_unitaire_hors_taxe);
            total = qte.multiply(pu);

        }
        else{
            BigDecimal jours = lire_valeur_champ(this.nombre_de_jours);
            BigDecimal personnes = lire_valeur_champ(this.nombre_de_personnes);
            BigDecimal prixJour = lire_valeur_champ(this.prix_unitaire_hors_taxe);
            total = jours.multiply(personnes).multiply(prixJour);
        }

        BigDecimal arrondi = total.setScale( 0, RoundingMode.HALF_UP );
        this.putClientProperty( "montant_hors_taxe", (int)arrondi.floatValue() );
        this.montant_hors_taxe.setText( formater_fcfa( arrondi ) );

    }

    private void lier_recalcul(JFormattedTextField... champs) {

        for (JFormattedTextField champ : champs) {
            if (champ == null) {
                continue;
            }
            champ.addPropertyChangeListener( "value", evt -> recalculer_montant_hors_taxe() );
            champ.addKeyListener(new KeyAdapter() {
                @Override
                public void keyReleased(KeyEvent e) {
                    valider_sans_erreur( champ );
                    recalculer_montant_hors_taxe();
                }
            });
        }

    }

    private void valider_sans_erreur(JFormattedTextField champ) {
        try {
            champ.commitEdit();
        } catch (Exception ignored) {
        }
    }

    private BigDecimal lire_valeur_champ(JFormattedTextField champ) {

        if (champ == null) {
            return BigDecimal.ZERO;
        }
        Object val = champ.getValue();
        if (val == null) {
            return BigDecimal.ZERO;
        }
        if (val instanceof BigDecimal bd) {
            return bd;
        }
        if (val instanceof Number num) {
            return BigDecimal.valueOf(num.doubleValue());
        }
        try {
            return new BigDecimal(val.toString().replace(" ", "").replace(',', '.'));
        } catch (NumberFormatException ex) {
            return BigDecimal.ZERO;
        }
    }

    private JFormattedTextField creer_champ_numerique( boolean autoriser_decimales ){

        DecimalFormatSymbols symboles = new DecimalFormatSymbols(Locale.FRANCE);
        symboles.setGroupingSeparator(' ');
        symboles.setDecimalSeparator('.');

        NumberFormat format = autoriser_decimales
            ? new DecimalFormat("#,##0.##", symboles)
            : new DecimalFormat("#,##0", symboles);
        format.setGroupingUsed(true);

        NumberFormatter formateur = new NumberFormatter(format);
        formateur.setValueClass(BigDecimal.class);
        formateur.setAllowsInvalid(true);
        formateur.setCommitsOnValidEdit(true);

        JFormattedTextField champ = new JFormattedTextField(formateur);
        champ.setHorizontalAlignment(SwingConstants.RIGHT);
        champ.setValue(BigDecimal.ZERO);
        return champ;

    }

    private static DecimalFormat creer_format_fcfa() {

        DecimalFormatSymbols symboles = new DecimalFormatSymbols(Locale.FRANCE);
        symboles.setGroupingSeparator(' ');
        DecimalFormat df = new DecimalFormat("#,##0", symboles);
        df.setGroupingUsed(true);
        return df;

    }

    private static String formater_fcfa(BigDecimal valeur) {

        return FORMAT_FCFA.format(valeur);

    }

}

class AgenceurLigne implements LayoutManager{

    @Override public void addLayoutComponent( String associated_string, Component component ){}
    @Override public void removeLayoutComponent( Component component ){}

    @Override public Dimension preferredLayoutSize( Container parent ){ return minimumLayoutSize( parent ); }

    @Override public Dimension minimumLayoutSize( Container parent ){

        int minimum_height = 0;
        for( int component = 0; component < parent.getComponentCount(); component++ ){

            if( parent.getComponent( component ).getMinimumSize().height > minimum_height )
                minimum_height = parent.getComponent( component ).getMinimumSize().height;

        }

        return new Dimension( 300, minimum_height );

    }

    @Override public void layoutContainer( Container parent ){

        Ligne ligne = ( Ligne )parent;

        float[] repartition_de_taille;
        JComponent[] composants;

        if( ligne.ligne_reguliere ){

            repartition_de_taille = Section.repartition_de_la_largeur;
            composants = new JComponent[]{ ligne.numero, ligne.libelle, ligne.prix_unitaire_hors_taxe, ligne.quantite, ligne.montant_hors_taxe };

        }
        else{
            repartition_de_taille = Section.repatition_de_larguer_main_doeuvre;
            composants = new JComponent[]{ ligne.numero, ligne.libelle, ligne.prix_unitaire_hors_taxe, ligne.nombre_de_jours, ligne.nombre_de_personnes, ligne.montant_hors_taxe };

        }

        int largeur = (int)parent.getSize().getWidth();

        int current_position = 0;

        for( int composant = 0; composant < composants.length; composant++ ){

            composants[ composant ].setBounds( current_position, 0, (int)( largeur * repartition_de_taille[ composant ] ), (int)parent.getSize().getHeight() );
            current_position += (int)( largeur * repartition_de_taille[ composant ] );

        }


    }


}
